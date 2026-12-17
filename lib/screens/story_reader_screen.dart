import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../config/ad_ids.dart';
import '../data/download_queue.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../widgets/novics_banner_ad.dart';
import '../data/library_repository.dart';
import 'story_details_screen.dart';

const String _sampleNovelText =
    'The wind carried the scent of rain across the quiet valley as the gates of the ancient archive finally swung open. For generations, storytellers had whispered of worlds bound between ink and imagination, waiting for someone bold enough to turn the first page.\n\n'
    'Every step inside echoed softly against towering stone pillars carved with forgotten emblems. In the center of the hall rested a single glowing manuscript, its pages shifting gently as if breathing on their own.\n\n'
    'Outside, distant thunder rolled over the ridge, illuminating the stained-glass dome in flashes of violet and gold. Whatever awaited beyond the threshold would change everything they thought they knew.\n\n'
    'Whether this journey would end in triumph or peril remained unwritten—but there was no turning back now.';

// Dark reading themes only, so the end-of-chapter section stays readable.
const List<({String name, Color bg, Color text})> _readerThemes = [
  (name: 'Dark', bg: Color(0xFF121214), text: Color(0xFFE4E4E7)),
  (name: 'Sepia', bg: Color(0xFFF4ECD8), text: Color(0xFF3B3126)),
  (name: 'Light', bg: Color(0xFFFAF9F6), text: Color(0xFF1C1C1E)),
  (name: 'OLED', bg: Color(0xFF000000), text: Color(0xFFD1D1D6)),
];

enum _ReaderMenu { share, download, saveImage }

class ReaderComment {
  final String id;
  final String user;
  final String time;
  final String text;
  final int? percent; // reading position when posted, null if untagged
  final String? replyTo; // name of the person this replies to
  int likes;
  bool isLiked;
  bool repliesOpen;
  final List<ReaderComment> replies;

  ReaderComment({
    required this.id,
    required this.user,
    required this.time,
    required this.text,
    this.percent,
    this.replyTo,
    this.likes = 0,
    this.isLiked = false,
    this.repliesOpen = false,
    List<ReaderComment>? replies,
  }) : replies = replies ?? [];
}

class StoryReaderScreen extends StatefulWidget {
  final Story story;
  final int chapterNumber;
  final bool isImageChapter;
  final double startPercent; // saved position in this chapter, 0 to 1

  const StoryReaderScreen({
    super.key,
    required this.story,
    required this.chapterNumber,
    required this.isImageChapter,
    this.startPercent = 0,
  });

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen>
    with WidgetsBindingObserver {
  // Space reserved for the floating bars on novel pages.
  static const _topBarSpace = 64.0;
  static const _bottomBarSpace = 100.0;
  static const _horizontalPadding = 22.0;
  int get _totalChapters => widget.story.totalChapters;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _completionKey = GlobalKey();
  final GlobalKey _captureKey = GlobalKey();
  final TextEditingController _commentController = TextEditingController();

  bool _showOverlay = true;
  bool _capturing = false; // true only while a comic page is being saved
  double _scrollProgress = 0.0;
  double _fontSize = 17.5;
  int _themeIndex = 0;
  bool _isFollowing = false;
  bool _isLiked = false;
  bool _isNavigatingNext = false;
  bool _finishSent = false;
  bool _restoring = false;
  bool get _isLastChapter => widget.chapterNumber >= _totalChapters;

  double? _topInset;
  double? _bottomInset;

  /// Opening chapter N means chapters 1 to N-1 are read, and N is current.
  /// Records that this chapter is being read. Doesn't mark anything finished.
  Future<void> _recordOpen() {
    return libraryRepository.saveReadingPosition(
      widget.story.id,
      widget.chapterNumber,
      _totalChapters,
    );
  }

  /// Saves the current spot so the play button can return to it.
  void _saveResumePoint() {
    if (_restoring) return;
    libraryRepository.saveReadingPosition(
      widget.story.id,
      widget.chapterNumber,
      _totalChapters,
      percent: _scrollProgress,
    );
  }

  /// Returns to the saved spot. Measures the chapter end first, so the
  /// position uses the same scale as the progress bar and comment tags.
  Future<void> _restoreResume() async {
    if (widget.startPercent <= 0 || !_scrollController.hasClients) return;

    _restoring = true;
    try {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scrollController.hasClients) return;

      final max = _scrollController.position.maxScrollExtent;
      final target = (widget.startPercent * _chapterEndOffset()).clamp(
        0.0,
        max,
      );
      _scrollController.jumpTo(target.toDouble());

      // Wait for the list to lay out at the new position before measuring again
      await WidgetsBinding.instance.endOfFrame;
    } finally {
      _restoring = false;
    }

    if (mounted) _updateProgress();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _themeIndex = (prefs.getInt('reader_theme') ?? 0).clamp(
        0,
        _readerThemes.length - 1,
      );
      _fontSize = (prefs.getDouble('reader_font_size') ?? 17.5).clamp(
        14.0,
        26.0,
      );
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_theme', _themeIndex);
    await prefs.setDouble('reader_font_size', _fontSize);
  }

  final List<ReaderComment> _sampleComments = [
    ReaderComment(
      id: 'c1',
      user: 'Arjun.K',
      time: '2h ago',
      text: 'That ending twist gave me chills!',
      percent: 35,
      likes: 4,
      replies: [
        ReaderComment(
          id: 'c1r1',
          user: 'Mira',
          time: '1h ago',
          text: 'Same, I did not see it coming.',
          replyTo: 'Arjun.K',
          likes: 1,
        ),
      ],
    ),
  ];

  List<String> get _comicPages => [
    // Replace with real chapter page assets later.
    widget.story.coverPath,
    widget.story.coverPath,
    widget.story.coverPath,
  ];

  ({String name, Color bg, Color text}) get _readerTheme =>
      _readerThemes[_themeIndex];

  /// Text color for the reading area and end-of-chapter section.
  Color get _ink => _readerTheme.text;

  /// Secondary text (times, labels, actions) in the same theme.
  Color get _muted => _ink.withValues(alpha: 0.6);

  String get _unit => widget.story.isComic ? 'Episode' : 'Chapter';

  /// Top-level comments plus all replies, for the "Comments (n)" headings.
  int get _totalComments =>
      _sampleComments.fold(0, (sum, c) => sum + 1 + c.replies.length);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPrefs(); // <-- new line
    WakelockPlus.enable();
    _scrollController.addListener(_updateProgress);
    _recordOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _preloadPages();
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await _restoreResume();
      _updateProgress();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    _saveResumePoint();
    _scrollController.removeListener(_updateProgress);
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveResumePoint();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = MediaQuery.of(context).padding;
    if (p.top > 0) _topInset = p.top;
    if (p.bottom > 0) _bottomInset = p.bottom;
  }

  void _toggleLike(ReaderComment c, [StateSetter? refreshSheet]) {
    setState(() {
      c.isLiked = !c.isLiked;
      c.likes += c.isLiked ? 1 : -1;
    });
    refreshSheet?.call(() {});
  }

  /// Marks this chapter read once the "Completed" line is on screen.
  void _checkChapterEnd() {
    if (_restoring || _finishSent || !mounted || !_scrollController.hasClients) return;

    if (_scrollController.position.userScrollDirection == ScrollDirection.idle) return;

    // Only count the chapter once the reader has scrolled
    if (_scrollController.offset <= 0) return;

    final box = _completionKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    // The "Completed" line must be in the lower part of the screen
    final screenHeight = MediaQuery.of(context).size.height;
    final lineTop = box.localToGlobal(Offset.zero).dy;
    if (lineTop > screenHeight * 0.8) return;

    _finishSent = true;
    final n = widget.chapterNumber;

    libraryRepository.markChapterFinished(widget.story.id, n);

    // Move the saved position to the next chapter, unless this was the last one
    final next = n < _totalChapters ? n + 1 : n;
    libraryRepository.saveReadingPosition(
      widget.story.id,
      next,
      _totalChapters,
    );
  }

  // ---------- Progress ----------

  /// Scroll offset at which the "Completed" line reaches the bottom of the
  /// screen. Progress is 100% from that point on.
  double _chapterEndOffset() {
    final max = _scrollController.position.maxScrollExtent;
    final box = _completionKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return max;

    final viewportHeight = MediaQuery.of(context).size.height;
    final completionContentY =
        _scrollController.offset + box.localToGlobal(Offset.zero).dy;

    return (completionContentY - viewportHeight).clamp(0.0, max);
  }

  void _updateProgress() {
    if (_restoring || !_scrollController.hasClients) return;
    _checkChapterEnd();

    final end = _chapterEndOffset();
    final next = end <= 0
        ? 1.0
        : (_scrollController.offset / end).clamp(0.0, 1.0);

    if ((next - _scrollProgress).abs() < 0.001) return;
    setState(() => _scrollProgress = next);
  }

  /// Bottom bar label: percentage read in the chapter.
  String get _pageLabel => '${(_scrollProgress * 100).toInt()}%';

  /// Scrolls the reader to a saved percentage of the chapter.
  void _jumpToPercent(int percent) {
    if (!_scrollController.hasClients) return;

    final target = (percent / 100) * _chapterEndOffset();

    _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }
  // ---------- Navigation ----------

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    _applySystemUi();
  }

  void _applySystemUi() {
    if (_showOverlay) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _goToChapter(int targetChapter) {
    if (targetChapter < 1 || _isNavigatingNext) return;
    if (targetChapter > _totalChapters) {
      _snack('You are up to date. More $_unit s coming soon.');
      return;
    }
    _isNavigatingNext = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: widget.story,
          chapterNumber: targetChapter,
          isImageChapter: widget.story.isImageChapter(targetChapter),
        ),
      ),
    );
  }

  void _changeFont(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(14.0, 26.0);
    });
    _savePrefs();
  }

  // ---------- Top-right menu actions ----------

  Future<void> _onMenuSelected(_ReaderMenu action) async {
    switch (action) {
      case _ReaderMenu.share:
        await _share();
      case _ReaderMenu.download:
        _download();
      case _ReaderMenu.saveImage:
        await _saveImage();
    }
  }

  /// Loads the comic pages first, so the chapter has its real height
  /// before progress is measured or the saved spot is restored.
  Future<void> _preloadPages() async {
    if (!widget.isImageChapter) return;
    for (final path in _comicPages.toSet()) {
      if (!mounted) return;
      try {
        await precacheImage(
          ResizeImage(AssetImage(path), width: 1080),
          context,
        );
      } catch (_) {}
    }
  }

  Future<void> _share() async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Reading ${widget.story.title}, $_unit ${widget.chapterNumber} on Novics',
      ),
    );
  }

  void _download() {
    final id = widget.story.id;
    final n = widget.chapterNumber;

    if (libraryRepository.isChapterDownloaded(id, n)) {
      _snack('$_unit $n is already downloaded');
      return;
    }
    if (downloadQueue.isActive(id, n)) {
      _snack('$_unit $n is already downloading');
      return;
    }

    downloadQueue.add(widget.story, n);
    _snack('Downloading $_unit $n');
  }

  /// Captures the visible comic page with the watermark and saves it to the gallery.
  Future<void> _saveImage() async {
    // Make sure the logo is decoded before the page is captured
    await precacheImage(const AssetImage(_watermarkAsset), context);

    setState(() => _capturing = true);
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame; // second frame so the logo paints

    final bytes = await _captureVisible();

    if (mounted) setState(() => _capturing = false);

    if (bytes == null) {
      _snack('Could not capture the page');
      return;
    }

    try {
      await Gal.putImageBytes(bytes);
      _snack('Saved to gallery');
    } catch (_) {
      _snack('Could not save the image');
    }
  }

  Future<Uint8List?> _captureVisible() async {
    final boundary =
        _captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  // ---------- Reading style sheet (novels) ----------

  void _openThemeSheet() {
    final accent = AppColors.novels;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reading style',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < _readerThemes.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _themeIndex = i);
                            _savePrefs(); // <-- new line
                            setSheetState(() {});
                          },
                          child: Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _readerThemes[i].bg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _themeIndex == i
                                    ? accent
                                    : Colors.white24,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              'Aa',
                              style: TextStyle(
                                color: _readerThemes[i].text,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Text size'),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.text_decrease_rounded),
                      onPressed: _fontSize > 14
                          ? () {
                              _changeFont(-1.5);
                              setSheetState(() {});
                            }
                          : null,
                    ),
                    Text(_fontSize.toStringAsFixed(1)),
                    IconButton(
                      icon: const Icon(Icons.text_increase_rounded),
                      onPressed: _fontSize < 26
                          ? () {
                              _changeFont(1.5);
                              setSheetState(() {});
                            }
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final Color accentColor = widget.story.isComic
        ? AppColors.comics
        : AppColors.novels;

    return Scaffold(
      backgroundColor: widget.isImageChapter ? Colors.black : _readerTheme.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          widget.isImageChapter
              ? GestureDetector(
                  onTap: _toggleOverlay,
                  child: _buildImagePageReader(accentColor),
                )
              : _buildTextNovelReader(accentColor),

          // Floating top bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            top: _showOverlay ? 0 : -100,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 4,
                bottom: 8,
                left: 8,
                right: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.95),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.story.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '$_unit ${widget.chapterNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Novels: background and text color, and text size
                  if (!widget.isImageChapter)
                    IconButton(
                      icon: const Icon(Icons.palette_outlined, size: 20),
                      tooltip: 'Reading style',
                      onPressed: _openThemeSheet,
                    ),

                  // Both: Share and Download. Comics also get Save image.
                  PopupMenuButton<_ReaderMenu>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    tooltip: 'More',
                    color: AppColors.elevatedSurface,
                    onSelected: _onMenuSelected,
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: _ReaderMenu.share,
                        child: _MenuRow(Icons.share_outlined, 'Share'),
                      ),
                      const PopupMenuItem(
                        value: _ReaderMenu.download,
                        child: _MenuRow(Icons.download_outlined, 'Download'),
                      ),
                      if (widget.isImageChapter)
                        const PopupMenuItem(
                          value: _ReaderMenu.saveImage,
                          child: _MenuRow(
                            Icons.photo_camera_outlined,
                            'Save image',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Floating bottom bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            bottom: _showOverlay ? 0 : -110,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: 8,
                bottom: MediaQuery.of(context).padding.bottom + 8,
                left: 16,
                right: 16,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.95),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _scrollProgress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              _isLiked ? Icons.favorite : Icons.favorite_border,
                              color: _isLiked ? Colors.redAccent : Colors.white,
                            ),
                            onPressed: () =>
                                setState(() => _isLiked = !_isLiked),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: Colors.white,
                            ),
                            tooltip: 'Comments',
                            onPressed: () => _showComments(accentColor),
                          ),
                        ],
                      ),
                      Text(
                        _pageLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Thin progress strip when bars are hidden
          if (!_showOverlay)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: LinearProgressIndicator(
                  value: _scrollProgress,
                  minHeight: 3,
                  backgroundColor: Colors.white12,
                  color: accentColor,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------- Comic: vertical scroll ----------

  Widget _buildImagePageReader(Color accentColor) {
    final samplePages = _comicPages;

    return RepaintBoundary(
      key: _captureKey,
      child: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _updateProgress();
                });
                return false;
              },
              child: ListView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: EdgeInsets.zero,
                children: [
                  ...samplePages.map(
                    (pagePath) => Image.asset(
                      pagePath,
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                      cacheWidth: 1080,
                    ),
                  ),
                  _buildEndOfChapterSection(accentColor),
                ],
              ),
            ),
          ),
          // Watermark appears only in the saved image
          if (_capturing) _watermark(),
        ],
      ),
    );
  }

  // Change this to recolor the watermark (e.g. Colors.black for light pages)
  static const Color _watermarkColor = Colors.white;
  static const String _watermarkAsset = 'assets/watermark/novics_watermark.png';

  Widget _watermark() {
    return Positioned(
      right: 12,
      bottom: 12,
      child: Stack(
        children: [
          // Dark shadow so the logo stays visible on bright pages
          Transform.translate(
            offset: const Offset(2, 2),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.black,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                _watermarkAsset,
                width: 140,
                fit: BoxFit.contain,
              ),
            ),
          ),
          ColorFiltered(
            colorFilter: ColorFilter.mode(_watermarkColor, BlendMode.srcIn),
            child: Image.asset(
              _watermarkAsset,
              width: 140,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Novel: vertical scroll ----------

  Widget _buildTextNovelReader(Color accentColor) {
    final mq = MediaQuery.of(context);

    return GestureDetector(
      onTap: _toggleOverlay,
      child: DefaultTextStyle(
        style: TextStyle(color: _ink),
        child: IconTheme(
          data: IconThemeData(color: _ink),
          child: ListView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              _horizontalPadding,
              (_topInset ?? mq.padding.top) + _topBarSpace,
              _horizontalPadding,
              (_bottomInset ?? mq.padding.bottom) + _bottomBarSpace,
            ),
            children: [
              Text(
                _sampleNovelText,
                style: TextStyle(fontSize: _fontSize, height: 1.8, color: _ink),
              ),
              const SizedBox(height: 36),
              _buildEndOfChapterSection(accentColor, horizontalPadding: 0),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Shared end-of-chapter section ----------

  Widget _buildEndOfChapterSection(
    Color accentColor, {
    double horizontalPadding = 16,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        28,
        horizontalPadding,
        110,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Completed line
          Row(
            children: [
              Expanded(child: Divider(color: _ink.withValues(alpha: 0.15))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$_unit ${widget.chapterNumber} Completed',
                  key: _completionKey,
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
              ),
              Expanded(child: Divider(color: _ink.withValues(alpha: 0.15))),
            ],
          ),
          const SizedBox(height: 20),

          // Creator row
          Row(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.person, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.story.isComic ? 'Artist' : 'Author',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          widget.story.creatorName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => setState(() => _isFollowing = !_isFollowing),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFollowing
                      ? AppColors.surface
                      : Colors.white,
                  foregroundColor: _isFollowing ? Colors.white : Colors.black,
                ),
                child: Text(_isFollowing ? 'Following' : 'Follow'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            _isLastChapter
                ? 'You have finished ${widget.story.title}! Thank you for reading.'
                : '$_unit ${widget.chapterNumber} completed! Thank you for reading.',
            style: TextStyle(fontSize: 15, height: 1.5, color: _ink),
          ),
          const SizedBox(height: 12),

          // Next chapter card (not shown on the last chapter)
          if (!_isLastChapter) ...[
            _buildNextChapterCard(),
            const SizedBox(height: 24),
          ],

          // Advertisement
          Center(
            child: NovicsBannerAd(
              adUnitId: AdIds.readerBanner,
              fixedSize: AdSize.mediumRectangle,
            ),
          ),

          const SizedBox(height: 24),

          // You may also like (last chapter only)
          if (_isLastChapter) ...[
            _buildYouMayAlsoLike(),
            const SizedBox(height: 24),
          ],

          // Comments
          Text(
            'Comments ($_totalComments)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _showComments(accentColor),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: const Text('Add a comment'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _ink,
              side: BorderSide(color: _ink.withValues(alpha: 0.24)),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 12),

          ..._sampleComments.map(
            (c) => _commentThread(
              c,
              ink: _ink,
              muted: _muted,
              onLike: (x) => _toggleLike(x),
              onReply: (p, t) =>
                  _showComments(accentColor, parent: p, target: t),
              onPercentTap: _jumpToPercent,
              onToggleReplies: () =>
                  setState(() => c.repliesOpen = !c.repliesOpen),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildYouMayAlsoLike() {
    final stories = similarStories(widget.story);
    if (stories.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'You may also like',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        _buildSuggestionRow(stories),
      ],
    );
  }

  Widget _buildSuggestionRow(List<Story> stories) {
    return SizedBox(
      height: 215,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        itemBuilder: (context, index) {
          final s = stories[index];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: s)),
            ),
            child: Container(
              width: 108,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 108,
                      height: 158,
                      color: AppColors.surface,
                      child: Image.asset(
                        s.coverPath,
                        fit: BoxFit.cover,
                        cacheWidth: 360,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.genre.join(' / '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNextChapterCard() {
    return Material(
      color: _ink.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _goToChapter(widget.chapterNumber + 1),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          height: 100,
          width: double.infinity,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  widget.story.coverPath,
                  width: 72,
                  height: 82,
                  fit: BoxFit.cover,
                  cacheWidth: 360,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Next $_unit',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_unit ${widget.chapterNumber + 1}',
                      style: TextStyle(fontSize: 13, color: _muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 28, color: _ink),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Comment row ----------

  /// One comment or reply: avatar, name and time, optional percentage,
  /// text, then the like and reply actions. [ink] and [muted] come from
  /// the surface the row sits on, so it stays readable in every theme.
  Widget _commentTile(
    ReaderComment c, {
    required Color ink,
    required Color muted,
    bool isReply = false,
    required VoidCallback onLike,
    required VoidCallback onReply,
    VoidCallback? onPercentTap,
  }) {
    final accent = widget.story.isComic ? AppColors.comics : AppColors.novels;
    final percent = c.percent;
    final actionStyle = TextStyle(
      fontSize: 11,
      color: muted,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: isReply ? 12 : 16,
            backgroundColor: accent.withValues(alpha: 0.2),
            child: Text(
              c.user.isNotEmpty ? c.user[0].toUpperCase() : '?',
              style: TextStyle(
                fontSize: isReply ? 10 : 13,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${c.user} • ${c.time}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (percent != null)
                      GestureDetector(
                        onTap: onPercentTap,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            '$percent%',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            if (c.replyTo != null)
                              TextSpan(
                                text: '@${c.replyTo} ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: ink,
                                ),
                              ),
                            TextSpan(text: c.text),
                          ],
                        ),
                        style: TextStyle(fontSize: 13, height: 1.4, color: ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    GestureDetector(
                      onTap: onLike,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            c.isLiked ? Icons.favorite : Icons.favorite_border,
                            size: 14,
                            color: c.isLiked ? Colors.redAccent : muted,
                          ),
                          if (c.likes > 0) ...[
                            const SizedBox(width: 4),
                            Text('${c.likes}', style: actionStyle),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    GestureDetector(
                      onTap: onReply,
                      behavior: HitTestBehavior.opaque,
                      child: Text('Reply', style: actionStyle),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A top-level comment, with a "N Replies" toggle and the replies
  /// shown underneath only when opened.
  Widget _commentThread(
    ReaderComment c, {
    required Color ink,
    required Color muted,
    required void Function(ReaderComment) onLike,
    required void Function(ReaderComment parent, ReaderComment target) onReply,
    required void Function(int percent) onPercentTap,
    required VoidCallback onToggleReplies,
  }) {
    final replyCount = c.replies.length;
    final actionStyle = TextStyle(
      fontSize: 11,
      color: muted,
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _commentTile(
          c,
          ink: ink,
          muted: muted,
          onLike: () => onLike(c),
          onReply: () => onReply(c, c),
          onPercentTap: c.percent == null
              ? null
              : () => onPercentTap(c.percent!),
        ),
        if (replyCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: 42, bottom: 10),
            child: GestureDetector(
              onTap: onToggleReplies,
              behavior: HitTestBehavior.opaque,
              child: Text(
                c.repliesOpen
                    ? 'Hide replies'
                    : '$replyCount ${replyCount == 1 ? 'Reply' : 'Replies'}',
                style: actionStyle,
              ),
            ),
          ),
        if (c.repliesOpen)
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final r in c.replies)
                  _commentTile(
                    r,
                    ink: ink,
                    muted: muted,
                    isReply: true,
                    onLike: () => onLike(r),
                    onReply: () => onReply(c, r),
                    onPercentTap: r.percent == null
                        ? null
                        : () => onPercentTap(r.percent!),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------- Comments bottom sheet ----------

  void _showComments(
    Color accentColor, {
    ReaderComment? parent,
    ReaderComment? target,
  }) {
    int? taggedPercent; // position the user tagged in the composer
    ReaderComment? replyParent =
        parent; // top-level comment being replied under
    ReaderComment? replyTarget = target; // comment the reply is for

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void send() {
              final text = _commentController.text.trim();
              if (text.isEmpty) return;

              final percent = taggedPercent;
              final parentComment = replyParent;
              final targetComment = replyTarget;

              final newComment = ReaderComment(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                user: 'You',
                time: 'Now',
                text: text,
                percent: percent,
                replyTo: targetComment?.user,
              );

              _commentController.clear();
              taggedPercent = null;
              replyParent = null;
              replyTarget = null;

              setState(() {
                if (parentComment == null) {
                  _sampleComments.insert(0, newComment);
                } else {
                  parentComment.replies.add(newComment);
                }
              });

              setSheetState(() {});
            }

            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;

                final focus = FocusScope.of(context);
                if (focus.hasFocus) {
                  // First Back press closes the keyboard.
                  focus.unfocus();
                } else {
                  Navigator.of(sheetContext).pop();
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Comments ($_totalComments)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(color: Colors.white12),

                        // Comment list (sheet is always dark)
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            children: _sampleComments
                                .map(
                                  (c) => _commentThread(
                                    c,
                                    ink: Colors.white,
                                    muted: AppColors.secondaryText,
                                    onLike: (x) =>
                                        _toggleLike(x, setSheetState),
                                    onReply: (p, t) => setSheetState(() {
                                      replyParent = p;
                                      replyTarget = t;
                                    }),
                                    onPercentTap: (percent) {
                                      Navigator.pop(sheetContext);
                                      _jumpToPercent(percent);
                                    },
                                    onToggleReplies: () {
                                      setState(
                                        () => c.repliesOpen = !c.repliesOpen,
                                      );
                                      setSheetState(() {});
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ),

                        // Composer: reply bar, tag button, tagged chip, text field
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (replyTarget != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Replying to ${replyTarget!.user}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => setSheetState(() {
                                          replyParent = null;
                                          replyTarget = null;
                                        }),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.local_offer_outlined,
                                      color: AppColors.pureWhite,
                                    ),
                                    tooltip: 'Tag current position',
                                    onPressed: () => setSheetState(() {
                                      taggedPercent = (_scrollProgress * 100)
                                          .round();
                                    }),
                                  ),
                                  if (taggedPercent != null)
                                    GestureDetector(
                                      onTap: () => setSheetState(
                                        () => taggedPercent = null,
                                      ),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 8),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          '$taggedPercent%',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: accentColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Expanded(
                                    child: TextField(
                                      controller: _commentController,
                                      cursorColor: accentColor,
                                      textInputAction: TextInputAction.send,
                                      onSubmitted: (_) => send(),
                                      decoration: InputDecoration(
                                        hintText: replyTarget == null
                                            ? 'Write a comment...'
                                            : 'Write a reply...',
                                        focusedBorder: UnderlineInputBorder(
                                          borderSide: BorderSide(
                                            color: AppColors.secondaryText,
                                            width: 2,
                                          ),
                                        ),
                                        suffixIcon:
                                            ValueListenableBuilder<
                                              TextEditingValue
                                            >(
                                              valueListenable:
                                                  _commentController,
                                              builder: (context, value, _) =>
                                                  IconButton(
                                                    icon: Icon(
                                                      Icons.send_rounded,
                                                      color: value.text.isEmpty
                                                          ? Colors.white38
                                                          : accentColor,
                                                    ),
                                                    onPressed: send,
                                                  ),
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MenuRow(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(label)],
    );
  }
}
