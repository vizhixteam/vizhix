import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import 'story_reader_screen.dart';
import '../data/library_repository.dart';
import '../widgets/app_image.dart';
import '../data/wallet_repository.dart';
import '../utils/count_format.dart';
import '../data/subscription_repository.dart';

class StoryDetailsScreen extends StatefulWidget {
  final Story story;
  final bool downloadedOnly;
  final Set<int> downloadedChapters;

  const StoryDetailsScreen({
    super.key,
    required this.story,
    this.downloadedOnly = false,
    this.downloadedChapters = const {},
  });

  @override
  State<StoryDetailsScreen> createState() => _StoryDetailsScreenState();
}

class _StoryDetailsScreenState extends State<StoryDetailsScreen> {
  bool _isSynopsisExpanded = false;

  bool get _isBookmarked => libraryRepository.isBookmarked(widget.story.id);

  @override
  void initState() {
    super.initState();
    libraryRepository.addListener(_onLibraryChanged);
  }

  @override
  void dispose() {
    libraryRepository.removeListener(_onLibraryChanged);
    super.dispose();
  }

  void _onLibraryChanged() {
    if (mounted) setState(() {});
  }
  // ...

  void _openChapter(int chapterNumber, bool isImageChapter) {
    final entry = libraryRepository.entryFor(widget.story.id);

    // Resume only the chapter the reader was in the middle of.
    double percent = 0.0;
    if (entry != null &&
        !entry.isCompleted &&
        entry.currentChapter == chapterNumber &&
        entry.resumePercent < 0.98) {
      percent = entry.resumePercent;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: widget.story,
          chapterNumber: chapterNumber,
          isImageChapter: isImageChapter,
          startPercent: percent,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final Color badgeColor = story.isComic ? Colors.pinkAccent : Colors.amber;
    final String badgeText = story.isComic ? 'Comic' : 'Novel';
    final String storygroup = story.isComic ? 'Episodes' : 'Chapters';
    final String storyunit = story.isComic ? 'Episode' : 'Chapter';
    final allChapters = List.generate(story.totalChapters, (i) => i + 1);
    final chapters = widget.downloadedOnly
        ? allChapters.where(widget.downloadedChapters.contains).toList()
        : allChapters;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // 1. Webtoon-Style Blurred Cover Header
          SliverAppBar(
            expandedHeight: 290,
            pinned: true,
            backgroundColor: AppColors.background,
            actions: [
              ListenableBuilder(
                listenable: subscriptionRepository,
                builder: (context, _) {
                  final subscribed = subscriptionRepository.isSubscribed(
                    story.id,
                  );
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: OutlinedButton(
                        onPressed: () {
                          final nowSubscribed = subscriptionRepository.toggle(
                            story.id,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                nowSubscribed
                                    ? 'Subscribed. You will get updates for this story'
                                    : 'Unsubscribed',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: subscribed
                              ? AppColors.pureWhite
                              : AppColors.pureWhite,
                          backgroundColor: subscribed
                              ? Colors.transparent
                              : Colors.transparent,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(subscribed ? 'Subscribed' : '+ Subscribe'),
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: Icon(
                  _isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: _isBookmarked ? Colors.white : Colors.white,
                ),
                onPressed: () async {
                  final wasBookmarked = _isBookmarked;
                  await libraryRepository.toggleBookmarkById(widget.story.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        wasBookmarked
                            ? 'Removed from Library'
                            : 'Added to your Library',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                color: AppColors.pureWhite,
                tooltip: 'Share',
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Read ${story.title} by ${story.creatorName} on Novics',
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Blurred Cover Backdrop
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Image.asset(
                      story.coverPath,
                      fit: BoxFit.cover,
                      cacheWidth: 300,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          AppColors.background.withValues(alpha: 0.92),
                          AppColors.background,
                        ],
                        stops: const [0.0, 0.75, 0.96],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -1,
                    height: 3,
                    child: Container(color: AppColors.background),
                  ),

                  // Foreground Cover + Info
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Crisp Cover Card with subtle shadow
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AppImage(
                              path: story.coverPath,
                              width: 115,
                              height: 168,
                              cacheWidth: 360,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Title, Badge & Genre
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badgeText,
                                  style: TextStyle(
                                    color: story.isComic
                                        ? Colors.white
                                        : Colors.black,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                story.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                story.genre.join(' / '),
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ListenableBuilder(
                                listenable: walletRepository,
                                builder: (context, _) => Row(
                                  children: [
                                    Icon(
                                      Icons.remove_red_eye_outlined,
                                      size: 15,
                                      color: badgeColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${formatCount(story.totalReads)} reads',
                                      style: TextStyle(
                                        color: AppColors.primaryText,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Image.asset(
                                      'assets/icons/flame.png',
                                      width: 20,
                                      height: 20,
                                      cacheWidth: 96,
                                    ),
                                    Text(
                                      '${formatCount(walletRepository.totalFlamesFor(story))} Flames',
                                      style: TextStyle(
                                        color: AppColors.primaryText,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Action Button + Expandable Synopsis + Episodes Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Expandable Synopsis
                  GestureDetector(
                    onTap: () => setState(
                      () => _isSynopsisExpanded = !_isSynopsisExpanded,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.story.creatorName,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),

                              const SizedBox(width: 2),

                              Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: badgeColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Step into the world of ${story.title}. Follow unforgettable characters through twists of fate, hidden secrets, and extraordinary adventures across realms where every choice shapes destiny.',
                            maxLines: _isSynopsisExpanded ? 10 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                      ),
                    ),
                  ),
                  if (story.subgenre.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in story.subgenre)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Episodes Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        storygroup,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${chapters.length} $storygroup',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // 3. Webtoon-Style Episode List Cards
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final chapterNum = chapters[index];
              final bool isImageChapter = story.isImageChapter(chapterNum);

              return InkWell(
                onTap: () => _openChapter(chapterNum, isImageChapter),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),

                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Episode Thumbnail
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AppImage(
                              path: story.coverPath,
                              width: 68,
                              height: 54,
                              cacheWidth: 200,
                              compact: true,
                            ),
                            Container(
                              width: 68,
                              height: 54,
                              color: Colors.black.withValues(alpha: 0.25),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Episode Title & Format Subtitle
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$storyunit $chapterNum',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              story.isComic
                                  ? 'Visual Comic Episode'
                                  : 'Text Novel Chapter',

                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatDate(story.releaseDate(chapterNum)),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }, childCount: chapters.length),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

String _formatDate(DateTime d) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[d.month - 1]} ${d.day}, ${d.year}';
}
