import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/ad_ids.dart';
import '../data/download_queue.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../widgets/novics_banner_ad.dart';
import '../data/library_repository.dart';
import '../widgets/app_image.dart';
import '../widgets/flame_sheet.dart';
import 'story_details_screen.dart';
import '../utils/count_format.dart';
import '../data/subscription_repository.dart';
import '../widgets/unlock_sheet.dart';
import '../data/unlock_repository.dart';
import '../data/local_revenue_service.dart';
import '../utils/snack.dart';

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
const List<({String name, String family})> _readerFonts = [
  (name: 'Lora', family: 'Lora'),
  (name: 'Literata', family: 'Literata'),
  (name: 'Source Serif', family: 'SourceSerif4'),
  (name: 'Merriweather', family: 'Merriweather'),
  (name: 'Crimson Pro', family: 'CrimsonPro'),
];

enum _ReaderMenu { subscribe, share, download, saveImage }

class ReaderComment {
  final String id;
  final String user;
  final DateTime postedAt;
  final String text;
  final int? percent; // reading position when posted, null if untagged
  final String? replyTo; // name of the person this replies to
  int likes;
  bool isLiked;
  bool repliesOpen;
  bool reported;
  bool isSpoiler;
  bool spoilerRevealed;
  final List<ReaderComment> replies;

  ReaderComment({
    required this.id,
    required this.user,
    required this.postedAt,
    required this.text,
    this.percent,
    this.replyTo,
    this.likes = 0,
    this.isLiked = false,
    this.repliesOpen = false,
    this.reported = false,
    this.isSpoiler = false,
    this.spoilerRevealed = false,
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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  // Space reserved for the floating bars on novel pages.
  static const _topBarSpace = 64.0;
  static const _bottomBarSpace = 100.0;
  static const _horizontalPadding = 22.0;
  static const int _maxCommentLength = 300;
  int get _totalChapters => widget.story.totalChapters;

  /// Story likes shown in the bottom bar: base count plus your own like.
  int get _storyLikes => widget.story.likes + (_isLiked ? 1 : 0);

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _completionKey = GlobalKey();
  final GlobalKey _captureKey = GlobalKey();
  final TextEditingController _commentController = TextEditingController();
  final TransformationController _zoomController = TransformationController();

  bool _showOverlay = true;
  bool _capturing = false; // true only while a comic page is being saved
  double _scrollProgress = 0.0;
  double _fontSize = 17.5;
  int _fontIndex = 0;
  double _lineHeight = 1.8;
  int _themeIndex = 0;
  bool _isFollowing = false;
  bool _isLiked = false;
  bool _isNavigatingNext = false;
  bool _finishSent = false;
  bool _restoring = false;
  bool _zoomed = false;
  int _activePointers = 0;
  late final AnimationController _flingController;
  double _dragVelocity = 0; // finger speed in pixels per second
  Duration? _lastMoveTime;
  static const double _dragSensitivity =
      1.4; // higher = moves further per swipe
  StateSetter? _sheetRefresh; // refreshes the comments sheet after a delete

  /// Comments ranked by score: likes, plus 2 points per reply.
  /// Ties go to the newer comment. Used by the chapter end and the sheet.
  List<ReaderComment> get _topComments {
    int score(ReaderComment c) => c.likes + c.replies.length * 2;

    return [..._sampleComments]..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      return byScore != 0 ? byScore : b.postedAt.compareTo(a.postedAt);
    });
  }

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

  void _onPointerCountChanged(int delta) {
    _activePointers = (_activePointers + delta).clamp(0, 10);
    if (delta > 0) {
      // A new touch stops any running momentum
      _flingController.stop();
      _lastMoveTime = null;
      _dragVelocity = 0;
    }
  }

  void _onPointerDragged(PointerMoveEvent event) {
    if (_zoomed || _activePointers != 1 || !_scrollController.hasClients) {
      return;
    }
    final pos = _scrollController.position;

    // Measure finger speed for the momentum after release
    final last = _lastMoveTime;
    if (last != null) {
      final seconds = (event.timeStamp - last).inMicroseconds / 1e6;
      if (seconds > 0) _dragVelocity = event.delta.dy / seconds;
    }
    _lastMoveTime = event.timeStamp;

    final target = (pos.pixels - event.delta.dy * _dragSensitivity).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    _scrollController.jumpTo(target.toDouble());
  }

  void _onPointerReleased(PointerEvent event) {
    _onPointerCountChanged(-1);
    if (_activePointers != 0 || _zoomed || !_scrollController.hasClients) {
      return;
    }

    // If the finger paused before lifting, there is no flick
    final last = _lastMoveTime;
    if (last == null ||
        event.timeStamp - last > const Duration(milliseconds: 80)) {
      _dragVelocity = 0;
    }
    _startFling();
  }

  void _startFling() {
    if (_dragVelocity.abs() < 200) return;

    final pos = _scrollController.position;
    final simulation = ClampingScrollSimulation(
      position: pos.pixels,
      // Scrolling moves opposite to the finger
      velocity: -_dragVelocity * _dragSensitivity,
      friction: 0.015,
    );
    _flingController.value = pos.pixels;
    _flingController.animateWith(simulation);
  }

  void _onFlingTick() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final value = _flingController.value.clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    _scrollController.jumpTo(value.toDouble());
  }

  void _onZoomChanged() {
    final zoomed = _zoomController.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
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
      _fontIndex = (prefs.getInt('reader_font') ?? 0).clamp(
        0,
        _readerFonts.length - 1,
      );
      _lineHeight = (prefs.getDouble('reader_line_height') ?? 1.8).clamp(
        1.4,
        2.4,
      );
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_theme', _themeIndex);
    await prefs.setDouble('reader_font_size', _fontSize);
    await prefs.setInt('reader_font', _fontIndex);
    await prefs.setDouble('reader_line_height', _lineHeight);
  }

  final List<ReaderComment> _sampleComments = [
    ReaderComment(
      id: 'c1',
      user: 'Arjun.K',
      postedAt: DateTime.now().subtract(const Duration(hours: 2)),
      text: 'That ending twist gave me chills!',
      percent: 35,
      likes: 4,
      replies: [
        ReaderComment(
          id: 'c1r1',
          user: 'Mira',
          postedAt: DateTime.now().subtract(const Duration(hours: 1)),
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
    _loadPrefs();
    WakelockPlus.enable();
    _scrollController.addListener(_updateProgress);
    _zoomController.addListener(_onZoomChanged);
    _flingController = AnimationController.unbounded(vsync: this)
      ..addListener(_onFlingTick);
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
    _zoomController.dispose();
    _flingController.dispose();
    revenueService.flushImpressions();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveResumePoint();
      revenueService.flushImpressions();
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
    if (_restoring ||
        _finishSent ||
        !mounted ||
        !_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.userScrollDirection ==
        ScrollDirection.idle) {
      return;
    }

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

  Future<void> _goToChapter(int targetChapter) async {
    if (targetChapter < 1 || _isNavigatingNext) return;
    if (targetChapter > _totalChapters) {
      _snack('You are up to date. More $_unit s coming soon.');
      return;
    }

    if (unlockRepository.isLocked(widget.story, targetChapter)) {
      final unlocked = await showUnlockSheet(
        context,
        widget.story,
        targetChapter,
      );
      if (!unlocked || !mounted) return;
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

  void _changeLineHeight(double delta) {
    setState(() {
      _lineHeight = double.parse((_lineHeight + delta).toStringAsFixed(1))
          .clamp(1.4, 2.4);
    });
    _savePrefs();
  }

  // ---------- Top-right menu actions ----------

  Future<void> _onMenuSelected(_ReaderMenu action) async {
    switch (action) {
      case _ReaderMenu.subscribe:
        final nowSubscribed = subscriptionRepository.toggle(widget.story.id);
        _snack(
          nowSubscribed
              ? 'Subscribed. You will get updates for this story'
              : 'Unsubscribed',
        );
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
    _zoomController.value = Matrix4.identity();
    // Make sure the logo is decoded before the page is captured
    try {
      await precacheImage(const AssetImage(_watermarkAsset), context);
    } catch (_) {
      _snack('Could not prepare the image');
      return;
    }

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
    showAppSnack(context, message);
  }

  // ---------- Reading style sheet (novels) ----------

  void _openThemeSheet() {
    final accent = AppColors.novels;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SingleChildScrollView(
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
                            _savePrefs();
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
                _stepperRow(
                  'Text size',
                  _fontSize.toStringAsFixed(1),
                  _fontSize > 14
                      ? () {
                          _changeFont(-1.5);
                          setSheetState(() {});
                        }
                      : null,
                  _fontSize < 26
                      ? () {
                          _changeFont(1.5);
                          setSheetState(() {});
                        }
                      : null,
                ),
                _stepperRow(
                  'Line spacing',
                  _lineHeight.toStringAsFixed(1),
                  _lineHeight > 1.4
                      ? () {
                          _changeLineHeight(-0.1);
                          setSheetState(() {});
                        }
                      : null,
                  _lineHeight < 2.4
                      ? () {
                          _changeLineHeight(0.1);
                          setSheetState(() {});
                        }
                      : null,
                ),
                const SizedBox(height: 8),
                const Text('Font'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _readerFonts.length; i++)
                      ChoiceChip(
                        label: Text(
                          _readerFonts[i].name,
                          style: TextStyle(fontFamily: _readerFonts[i].family),
                        ),
                        selected: _fontIndex == i,
                        selectedColor: accent.withValues(alpha: 0.3),
                        onSelected: (_) {
                          setState(() => _fontIndex = i);
                          _savePrefs();
                          setSheetState(() {});
                        },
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

  Widget _stepperRow(
    String label,
    String value,
    VoidCallback? onMinus,
    VoidCallback? onPlus,
  ) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        IconButton(icon: const Icon(Icons.remove_rounded), onPressed: onMinus),
        SizedBox(width: 40, child: Text(value, textAlign: TextAlign.center)),
        IconButton(icon: const Icon(Icons.add_rounded), onPressed: onPlus),
      ],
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
                      PopupMenuItem(
                        value: _ReaderMenu.subscribe,
                        child: _MenuRow(
                          subscriptionRepository.isSubscribed(widget.story.id)
                              ? Icons.notifications_active_outlined
                              : Icons.add_alert_outlined,
                          subscriptionRepository.isSubscribed(widget.story.id)
                              ? 'Subscribed'
                              : 'Subscribe',
                        ),
                      ),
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
                          Row(
                            children: [
                              _ActionCount(
                                icon: _isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: _isLiked
                                    ? Colors.redAccent
                                    : Colors.white,
                                count: _storyLikes,
                                onTap: () =>
                                    setState(() => _isLiked = !_isLiked),
                              ),
                              const SizedBox(width: 8),
                              _ActionCount(
                                icon: Icons.chat_bubble_outline_rounded,
                                color: Colors.white,
                                count: _totalComments,
                                onTap: () => _showComments(accentColor),
                              ),
                            ],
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
            child: Listener(
              onPointerDown: (_) => _onPointerCountChanged(1),
              onPointerUp: _onPointerReleased,
              onPointerCancel: _onPointerReleased,
              onPointerMove: _onPointerDragged,
              child: InteractiveViewer(
                transformationController: _zoomController,
                minScale: 1.0,
                maxScale: 4.0,
                panEnabled: _zoomed,
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _updateProgress();
                    });
                    return false;
                  },
                  child: ListView(
                    controller: _scrollController,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      ...samplePages.map(
                        (pagePath) => AppImage(
                          path: pagePath,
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
                style: TextStyle(
                  fontFamily: _readerFonts[_fontIndex].family,
                  fontFamilyFallback: const ['NotoSerifTamil'],
                  fontSize: _fontSize,
                  height: _lineHeight,
                  color: _ink,
                ),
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
              onImpression: () => revenueService.recordBannerImpression(
                story: widget.story,
                episode: widget.chapterNumber,
              ),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Become a Fan!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _ink,
            ),
          ),

          const SizedBox(height: 12),

          // Donate box (under the ad)
          _buildDonateBox(),
          const SizedBox(height: 24),

          // You may also like (last chapter only)
          if (_isLastChapter) ...[
            _buildYouMayAlsoLike(),
            const SizedBox(height: 24),
          ],

          // Comments
          Text(
            'Comments (${formatCount(_totalComments)})',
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

          ..._topComments
              .take(5)
              .map(
                (c) => _commentThread(
                  c,
                  ink: _ink,
                  muted: _muted,
                  onLike: (x) => _toggleLike(x),
                  onReply: (p, t) =>
                      _showComments(accentColor, parent: p, target: t),
                  onPercentTap: _jumpToPercent,
                  onReport: _reportComment,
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
                      child: AppImage(
                        path: s.coverPath,
                        width: 108,
                        height: 158,
                        cacheWidth: 360,
                        compact: true,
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

  Widget _buildDonateBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _ink.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _ink.withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.story.isComic
                    ? 'Donate to the artist with Flames'
                    : 'Donate to the author with Flames',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ElevatedButton(
                  onPressed: () => showFlameSheet(context, widget.story),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.pureWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/flame.svg',
                    width: 26,
                    height: 26,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNextChapterCard() {
    final nextChapter = widget.chapterNumber + 1;
    final nextLocked = unlockRepository.isLocked(widget.story, nextChapter);

    return Material(
      color: _ink.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _goToChapter(nextChapter),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          height: 100,
          width: double.infinity,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AppImage(
                  path: widget.story.coverPath,
                  width: 72,
                  height: 82,
                  cacheWidth: 360,
                  compact: true,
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
                      nextLocked
                          ? '$_unit $nextChapter · Locked'
                          : '$_unit $nextChapter',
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
    required VoidCallback onReport,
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c.user} • ${timeAgo(c.postedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: muted,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 28,
                      height: 24,
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        tooltip: 'More',
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          size: 18,
                          color: muted,
                        ),
                        color: AppColors.elevatedSurface,
                        onSelected: (value) {
                          if (value == 'delete') {
                            _confirmDeleteComment(c);
                          } else {
                            onReport();
                          }
                        },
                        itemBuilder: (_) => c.user == 'You'
                            ? const [
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: Colors.redAccent,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Delete',
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ]
                            : [
                                PopupMenuItem(
                                  value: 'report',
                                  enabled: !c.reported,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.flag_outlined, size: 20),
                                      const SizedBox(width: 12),
                                      Text(c.reported ? 'Reported' : 'Report'),
                                    ],
                                  ),
                                ),
                              ],
                      ),
                    ),
                  ],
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
                      child: c.isSpoiler && !c.spoilerRevealed
                          ? GestureDetector(
                              onTap: () {
                                setState(() => c.spoilerRevealed = true);
                                _sheetRefresh?.call(() {});
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: muted.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.visibility_off_outlined,
                                      size: 14,
                                      color: muted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Spoiler Alert · Tap to show',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Text.rich(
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
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: ink,
                              ),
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
                            Text(formatCount(c.likes), style: actionStyle),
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
    required void Function(ReaderComment) onReport,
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
          onReport: () => onReport(c),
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
                    onReport: () => onReport(r),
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

  Future<void> _confirmDeleteComment(ReaderComment c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _sampleComments.remove(c);
      for (final top in _sampleComments) {
        top.replies.remove(c);
      }
    });
    _sheetRefresh?.call(() {}); // update the comments sheet if it is open
  }

  Future<void> _reportComment(ReaderComment c) async {
    if (c.reported) {
      _snack('You already reported this comment');
      return;
    }

    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Report comment',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            for (final r in const [
              'Spam or ads',
              'Abusive or hateful',
              'Other',
            ])
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(r),
                onTap: () => Navigator.pop(sheetContext, r),
              ),
          ],
        ),
      ),
    );

    if (reason == null || !mounted) return;
    setState(() => c.reported = true);
    _snack('Thanks, we will review this comment');
  }

  // ---------- Comments bottom sheet ----------

  void _showComments(
    Color accentColor, {
    ReaderComment? parent,
    ReaderComment? target,
  }) {
    int? taggedPercent; // position the user tagged in the composer
    bool spoilerTag = false; // the comment being written is a spoiler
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
              final isSpoiler = spoilerTag;
              spoilerTag = false;

              final newComment = ReaderComment(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                user: 'You',
                postedAt: DateTime.now(),
                text: text,
                percent: percent,
                replyTo: targetComment?.user,
                isSpoiler: isSpoiler,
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

            _sheetRefresh = setSheetState;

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
                            children: [
                              ..._topComments.map(
                                (c) => _commentThread(
                                  c,
                                  ink: Colors.white,
                                  muted: AppColors.secondaryText,
                                  onLike: (x) => _toggleLike(x, setSheetState),
                                  onReply: (p, t) => setSheetState(() {
                                    replyParent = p;
                                    replyTarget = t;
                                  }),
                                  onPercentTap: (percent) {
                                    Navigator.pop(sheetContext);
                                    _jumpToPercent(percent);
                                  },
                                  onReport: _reportComment,
                                  onToggleReplies: () {
                                    setState(
                                      () => c.repliesOpen = !c.repliesOpen,
                                    );
                                    setSheetState(() {});
                                  },
                                ),
                              ),
                            ],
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
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: SizedBox(
                                    height: 32,
                                    child: Row(
                                      children: [
                                        Text(
                                          'Spoiler alert',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: spoilerTag
                                                ? AppColors.pureWhite
                                                : AppColors.secondaryText,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Transform.translate(
                                          offset: const Offset(-6, 0),
                                          child: Transform.scale(
                                            scale: 0.65,
                                            child: Switch(
                                              value: spoilerTag,
                                              activeThumbColor:
                                                  AppColors.pureWhite,
                                              activeTrackColor: AppColors
                                                  .pureWhite
                                                  .withValues(alpha: 0.4),
                                              onChanged: (v) => setSheetState(
                                                () => spoilerTag = v,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
                                      maxLength: _maxCommentLength,
                                      buildCounter:
                                          (
                                            context, {
                                            required currentLength,
                                            required isFocused,
                                            required maxLength,
                                          }) {
                                            if (currentLength <
                                                _maxCommentLength - 50) {
                                              return null;
                                            }
                                            return Text(
                                              '$currentLength/$_maxCommentLength',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color:
                                                    currentLength >=
                                                        _maxCommentLength
                                                    ? Colors.redAccent
                                                    : AppColors.secondaryText,
                                              ),
                                            );
                                          },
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
    ).whenComplete(() => _sheetRefresh = null);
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

/// Icon with its count right beside it. Hides the count when it is 0.
class _ActionCount extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback onTap;

  const _ActionCount({
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                formatCount(count),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Just now", "5m ago", "2h ago", "3d ago", or a date after a week.
String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inHours < 1) return '${d.inMinutes}m ago';
  if (d.inDays < 1) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${t.day}/${t.month}/${t.year}';
}
