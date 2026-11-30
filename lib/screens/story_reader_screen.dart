import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';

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
  final ScrollController _scrollController = ScrollController();
  bool _showOverlay = true; // Tap anywhere to toggle full-screen reading
  double _scrollProgress = 0.0;
  double _fontSize = 17.5;

  final TextEditingController _commentController = TextEditingController();
  bool _isNavigatingNext = false;
  double _pullUpAmount = 0.0;

  final List<Map<String, String>> _sampleComments = [
    {
      'user': 'Arjun.K',
      'time': '2h ago',
      'text': 'That ending twist game me chills!',
    },
  ];

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final over =(notification.metrics.pixels - notification.metrics.maxScrollExtent)
           .clamp(0.0, 100.0);
      setState(() => _pullUpAmount =over); 
      if (over >= 65) _goToChapter(widget.chapterNumber + 1);
    } else if (notification is ScrollEndNotification && _pullUpAmount > 0) {
      setState(() => _pullUpAmount = 0.0);
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateProgress);
  }

  void _updateProgress() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;
    setState(() {
      _scrollProgress = (_scrollController.offset / maxScroll).clamp(0.0, 1.0);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateProgress);
    _scrollController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final Color accentColor = widget.story.isComic
        ? Colors.pinkAccent
        : Colors.amber;

    return Scaffold(
      backgroundColor: Colors.black, // Pure black for distraction-free reading
      body: Stack(
        children: [
          // 1. Tap-to-Toggle Full-Screen Reader Content
          NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,

            child: GestureDetector(
              onTap: () => setState(() => _showOverlay = !_showOverlay),
              child: widget.isImageChapter
                  ? _buildImagePageReader(accentColor)
                  : _buildTextNovelReader(accentColor),
            ),
          ),

          // 2. Floating Top Bar (Slides smoothly in/out)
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
                          'Episode ${widget.chapterNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Font Size Adjuster (Prose Novels Only)
                  if (!widget.isImageChapter) ...[
                    IconButton(
                      icon: const Icon(Icons.text_decrease_rounded, size: 20),
                      onPressed: () {
                        if (_fontSize > 14) setState(() => _fontSize -= 1.5);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.text_increase_rounded, size: 20),
                      onPressed: () {
                        if (_fontSize < 26) setState(() => _fontSize += 1.5);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. Floating Bottom Bar (Prev / Progress / Next)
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
                  // Live Reading Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _scrollProgress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.purpleAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: widget.chapterNumber > 1
                            ? () => _goToChapter(widget.chapterNumber - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        label: const Text('Prev Ep.'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                      ),
                      Text(
                        '${(_scrollProgress * 100).toInt()}%',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _goToChapter(widget.chapterNumber + 1),
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: const Text('Next Ep.'),
                        iconAlignment: IconAlignment.end,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.purpleAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Seamless Vertical Comic / Designed Page Viewer
  Widget _buildImagePageReader(Color accentColor) {
    final List<String> samplePages = [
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

  // Distraction-Free Dark Novel Reader
  Widget _buildTextNovelReader(Color accentColor) {
    return ListView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(22, 100, 22, 120),
      children: [
        Text(
          'Episode ${widget.chapterNumber}',
          style: TextStyle(
            fontSize: _fontSize + 6,
            fontWeight: FontWeight.bold,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'The wind carried the scent of rain across the quiet valley as the gates of the ancient archive finally swung open. For generations, storytellers had whispered of worlds bound between ink and imagination, waiting for someone bold enough to turn the first page.\n\n'
          'Every step inside echoed softly against towering stone pillars carved with forgotten emblems. In the center of the hall rested a single glowing manuscript, its pages shifting gently as if breathing on their own.\n\n'
          'Outside, distant thunder rolled over the ridge, illuminating the stained-glass dome in flashes of violet and gold. Whatever awaited beyond the threshold would change everything they thought they knew.\n\n'
          'Whether this journey would end in triumph or peril remained unwritten—but there was no turning back now.',
          style: TextStyle(
            fontSize: _fontSize,
            height: 1.8,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 36),
        _buildEndOfChapterSection(accentColor),
      ],
    );
  }

  Widget _buildEndOfChapterSection(Color accentColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Completed Line
          Row(
            children: [
              const Expanded(child: Divider(color: Colors.white12)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Episode ${widget.chapterNumber} Completed',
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

          // 2. Banner Ad
          Container(
            height: 90,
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

          // 3. Comments Section
          Text(
            'Comments (${_sampleComments.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _commentController,
            decoration: InputDecoration(
              hintText: 'Write a comment...',
              suffixIcon: IconButton(
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.purpleAccent,
                ),
                onPressed: () {
                  if (_commentController.text.trim().isEmpty) return;
                  setState(() {
                    _sampleComments.insert(0, {
                      'user': 'You',
                      'time': 'Now',
                      'text': _commentController.text.trim(),
                    });
                    _commentController.clear();
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          ..._sampleComments.map(
            (c) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${c['user']} • `${c['time']}',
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

          // 4. Pull-Up Next Episode Box
          GestureDetector(
            onTap: () => _goToChapter(widget.chapterNumber + 1),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.keyboard_double_arrow_up_rounded,
                    color: Colors.purpleAccent,
                  ),
                  Text(
                    'Pull up for Episode ${widget.chapterNumber + 1}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
