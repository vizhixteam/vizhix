import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';

const String _sampleNovelText =
    'The wind carried the scent of rain across the quiet valley as the gates of the ancient archive finally swung open. For generations, storytellers had whispered of worlds bound between ink and imagination, waiting for someone bold enough to turn the first page.\n\n'
    'Every step inside echoed softly against towering stone pillars carved with forgotten emblems. In the center of the hall rested a single glowing manuscript, its pages shifting gently as if breathing on their own.\n\n'
    'Outside, distant thunder rolled over the ridge, illuminating the stained-glass dome in flashes of violet and gold. Whatever awaited beyond the threshold would change everything they thought they knew.\n\n'
    'Whether this journey would end in triumph or peril remained unwritten—but there was no turning back now.';

class StoryReaderScreen extends StatefulWidget {
  final Story story;
  final int chapterNumber;
  final bool isImageChapter;

  const StoryReaderScreen({
    super.key,
    required this.story,
    required this.chapterNumber,
    required this.isImageChapter,
  });

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  // Space reserved for the floating bars on novel pages.
  static const _topBarSpace = 64.0;
  static const _bottomBarSpace = 100.0;
  static const _horizontalPadding = 22.0;

  // Comic pages (replace with real chapter pages later).
  final List<String> _comicPages = const [];

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _completionKey = GlobalKey();
  final TextEditingController _commentController = TextEditingController();

  bool _showOverlay = true;
  double _scrollProgress = 0.0;
  double _fontSize = 17.5;
  bool _isFollowing = false;
  bool _isLiked = false;
  bool _isNavigatingNext = false;

  final List<Map<String, String>> _sampleComments = [
    {
      'user': 'Arjun.K',
      'time': '2h ago',
      'text': 'That ending twist game me chills!',
    },
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateProgress);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateProgress);
    _scrollController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  // ---------- Progress ----------

  void _updateProgress() {
    if (!_scrollController.hasClients) return;

    final completionContext = _completionKey.currentContext;
    final completionBox = completionContext?.findRenderObject() as RenderBox?;
    final completionOffset = completionBox?.localToGlobal(Offset.zero).dy;

    final targetScrollOffset = completionOffset == null
        ? _scrollController.position.maxScrollExtent
        : _scrollController.offset + completionOffset;

    if (targetScrollOffset <= 0) {
      if (_scrollProgress != 0) {
        setState(() => _scrollProgress = 0);
      }
      return;
    }

    final nextProgress = (_scrollController.offset / targetScrollOffset).clamp(
      0.0,
      1.0,
    );

    if ((nextProgress - _scrollProgress).abs() < 0.001) return;

    setState(() => _scrollProgress = nextProgress);
  }

  /// Progress for the bottom bar strip (scroll-based for novels and comics).
  double get _progress => _scrollProgress;

  /// Novels have no fixed pages, so the bottom bar shows a percentage.
  String get _pageLabel {
    if (widget.isImageChapter) {
      final total = _comicPages.isEmpty ? 1 : _comicPages.length;
      final current = (_scrollProgress * total).ceil().clamp(1, total);
      return 'Page $current of $total';
    }
    return '${(_scrollProgress * 100).toInt()}%';
  }

  // ---------- Navigation ----------

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
  }

  void _goToChapter(int targetChapter) {
    if (targetChapter < 1 || _isNavigatingNext) return;

    _isNavigatingNext = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: widget.story,
          chapterNumber: targetChapter,
          isImageChapter: widget.isImageChapter,
        ),
      ),
    );
  }

  void _changeFont(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(14.0, 26.0);
    });
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final Color accentColor = widget.story.isComic
        ? AppColors.comics
        : AppColors.novels;

    return Scaffold(
      backgroundColor: Colors.black,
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
                right: 12,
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
                          'Chapter ${widget.chapterNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Font size controls (novels only)
                  if (!widget.isImageChapter) ...[
                    IconButton(
                      icon: const Icon(Icons.text_decrease_rounded, size: 20),
                      onPressed: _fontSize > 14
                          ? () => _changeFont(-1.5)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.text_increase_rounded, size: 20),
                      onPressed: _fontSize < 26 ? () => _changeFont(1.5) : null,
                    ),
                  ],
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
                      value: _progress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          _isLiked ? Icons.favorite : Icons.favorite_border,
                          color: _isLiked ? Colors.redAccent : Colors.white,
                        ),
                        onPressed: () => setState(() => _isLiked = !_isLiked),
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
                  value: _progress,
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
    final List<String> samplePages = [
      // Replace this placeholder with real chapter page assets.
      widget.story.coverPath,
      widget.story.coverPath,
      widget.story.coverPath,
    ];

    return InteractiveViewer(
      minScale: 1.0,
      maxScale: 3.0,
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
    );
  }

  // ---------- Novel: vertical scroll ----------

  Widget _buildTextNovelReader(Color accentColor) {
    final mq = MediaQuery.of(context);

    return GestureDetector(
      onTap: _toggleOverlay,
      child: ListView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          _horizontalPadding,
          mq.padding.top + _topBarSpace,
          _horizontalPadding,
          mq.padding.bottom + _bottomBarSpace,
        ),
        children: [
          Text(
            _sampleNovelText,
            style: TextStyle(
              fontSize: _fontSize,
              height: 1.8,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 36),
          _buildEndOfChapterSection(accentColor, horizontalPadding: 0),
        ],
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
              const Expanded(child: Divider(color: Colors.white12)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Chapter ${widget.chapterNumber} Completed',
                  key: _completionKey,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Colors.white12)),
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          widget.story.isComic ? 'Jane Doe' : 'John Smith',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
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
            'Chapter ${widget.chapterNumber} completed! Thank you for reading. Wait for the next chapter to be released soon.',
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 12),

          // Next chapter card
          Material(
            color: AppColors.surface,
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
                          const Text(
                            'Next Chapter',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Chapter ${widget.chapterNumber + 1}',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 28),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Advertisement placeholder
          Text(
            'Advertisement',
            style: TextStyle(fontSize: 14, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 8),
          Container(
            height: 250,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'Banner Ad Placeholder',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // More by creator
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              'Also by the ${widget.story.isComic ? 'Artist' : 'Author'}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),

          // Comments
          Text(
            'Comments (${_sampleComments.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _showComments(accentColor),
            icon: const Icon(Icons.comment_outlined),
            label: const Text('Add a comment'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white24),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 12),
          ..._sampleComments.map(
            (c) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${c['user']} • ${c['time']}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                c['text'] ?? '',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ---------- Comments bottom sheet ----------

  void _showComments(Color accentColor) {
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

              _commentController.clear();

              setState(() {
                _sampleComments.insert(0, {
                  'user': 'You',
                  'time': 'Now',
                  'text': text,
                });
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
                          'Comments (${_sampleComments.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(color: Colors.white12),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            children: _sampleComments
                                .map(
                                  (c) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '${c['user']} • ${c['time']}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      c['text'] ?? '',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: TextField(
                            controller: _commentController,
                            cursorColor: accentColor,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => send(),
                            decoration: InputDecoration(
                              hintText: 'Write a comment...',
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: accentColor,
                                  width: 2,
                                ),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  Icons.send_rounded,
                                  color: accentColor,
                                ),
                                onPressed: send,
                              ),
                            ),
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
