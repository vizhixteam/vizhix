import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import 'story_reader_screen.dart';
import '../data/library_repository.dart';
import '../widgets/app_image.dart';
import '../data/gift_repository.dart';
import '../utils/count_format.dart';
import '../data/subscription_repository.dart';
import '../data/unlock_repository.dart';
import '../widgets/unlock_sheet.dart';
import '../utils/snack.dart';
import '../data/language_repository.dart';
import '../widgets/language_sheet.dart';
import '../utils/language_label.dart';
import '../data/language_progress_repository.dart';
import '../utils/require_sign_in.dart';
import '../widgets/creator_verified_tick.dart';
import '../screens/public_profile_screen.dart';
import '../utils/series_share.dart';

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
    unlockRepository.addListener(_onLibraryChanged);
    languageRepository.addListener(_onLibraryChanged);
    giftRepository.addListener(_onLibraryChanged);
    giftRepository.refresh(widget.story.id);
  }

  @override
  void dispose() {
    libraryRepository.removeListener(_onLibraryChanged);
    unlockRepository.removeListener(_onLibraryChanged);
    languageRepository.removeListener(_onLibraryChanged);
    giftRepository.removeListener(_onLibraryChanged);
    super.dispose();
  }

  void _onLibraryChanged() {
    if (mounted) setState(() {});
  }

  String _episodeSubtitle(Story story, String language, int chapterNum) {
    final date = _formatDate(story.releaseDate(chapterNum, language: language));
    final freeIn = unlockRepository.freeInLabel(story, language, chapterNum);
    return freeIn == null ? date : '$date • $freeIn';
  }

  bool _isRead(Story story, String language, int chapterNum) {
    final p = languageProgressRepository.progressFor(story.id, language);
    return p != null && chapterNum <= p.finishedChapters;
  }

  // ...
  Widget _unlockLegend(Story story) {
    final textStyle = TextStyle(fontSize: 11, color: AppColors.secondaryText);

    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_open_rounded, size: 14, color: AppColors.success),
            const SizedBox(width: 4),
            Text('Unlocked by you', style: textStyle),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.ondemand_video_rounded,
              size: 14,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Text('Watch an ad', style: textStyle),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.monetization_on_rounded, size: 14, color: _coinGold),
            const SizedBox(width: 4),
            Text('Coins', style: textStyle),
          ],
        ),
      ],
    );
  }

  static const Color _coinGold = Color(0xFFFFC83D);

  Widget _episodeTrailing(Story story, String language, int chapterNum) {
    // Unlocked by the reader in this language: green open padlock
    if (unlockRepository.isUnlockedByReader(story, language, chapterNum)) {
      return Icon(Icons.lock_open_rounded, size: 18, color: AppColors.success);
    }

    // Free: nothing
    if (!unlockRepository.isLocked(story, language, chapterNum)) {
      return const SizedBox.shrink();
    }

    final adState = unlockRepository.adIconState(story, language, chapterNum);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (adState != AdState.none) ...[
          Icon(
            Icons.ondemand_video_rounded,
            size: 18,
            color: adState == AdState.active
                ? AppColors.primary
                : AppColors.mutedText,
          ),
          const SizedBox(width: 8),
        ],
        Icon(Icons.monetization_on_rounded, size: 18, color: _coinGold),
        const SizedBox(width: 3),
        Text(
          '${unlockRepository.coinPrice(story)}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _coinGold,
          ),
        ),
      ],
    );
  }

  Widget _languageButton(Story story) {
    final active = story.hasMultipleLanguages;
    final current = languageRepository.selectedFor(story);
    final color = active ? AppColors.pureWhite : AppColors.mutedText;

    return GestureDetector(
      onTap: active ? () => showLanguageSheet(context, story) : null,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? const Color(0xFF4A4A5C) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language_rounded, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              languageLabel(current),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openChapter(
    int chapterNumber,
    bool isImageChapter,
    String language,
  ) async {
    if (unlockRepository.isLocked(widget.story, language, chapterNumber)) {
      final unlocked = await showUnlockSheet(
        context,
        widget.story,
        language,
        chapterNumber,
      );
      if (!unlocked || !mounted) return;
    }

    final percent = languageProgressRepository.percentFor(
      widget.story.id,
      language,
      chapterNumber,
    );

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: widget.story,
          chapterNumber: chapterNumber,
          isImageChapter: isImageChapter,
          startPercent: percent,
          language: language,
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
    final language = languageRepository.selectedFor(story);
    final allChapters = List.generate(
      story.chaptersFor(language),
      (i) => i + 1,
    );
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
                        onPressed: () async {
                          if (!await requireSignIn(
                            context,
                            reason: 'to subscribe to series',
                          )) {
                            return;
                          }
                          if (!context.mounted) return;
                          final nowSubscribed = subscriptionRepository.toggle(
                            story.id,
                          );
                          showAppSnack(
                            context,
                            nowSubscribed
                                ? 'Subscribed. You will get updates for this story'
                                : 'Unsubscribed',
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
                  final nowOn = await libraryRepository.toggleBookmarkById(
                    widget.story.id,
                  );
                  if (!context.mounted) return;
                  if (nowOn == wasBookmarked) {
                    showAppSnack(
                      context,
                      'Could not save. Check your internet and try again.',
                    );
                    return;
                  }
                  showAppSnack(
                    context,
                    nowOn ? 'Added to your Library' : 'Removed from Library',
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                color: AppColors.pureWhite,
                tooltip: 'Share',
                onPressed: () => shareSeries(
                  story.id,
                  'Read ${story.titleFor(language)} by ${story.creatorName} on Novics',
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
                    child: AppImage(
                      path: story.coverPath,
                      width: double.infinity,
                      height: 290,
                      cacheWidth: 300,
                      compact: true,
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
                              Row(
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
                                  const SizedBox(width: 8),
                                  _languageButton(story),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                story.titleFor(
                                  languageRepository.selectedFor(story),
                                ),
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
                                listenable: giftRepository,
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
                                    SvgPicture.asset(
                                      'assets/icons/gift.svg',
                                      width: 18,
                                      height: 18,
                                    ),
                                    Text(
                                      '${formatCount(giftRepository.totalFor(story))} Gifts',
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
                              GestureDetector(
                                onTap: widget.story.creatorId == null
                                    ? null
                                    : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PublicProfileScreen(
                                            creatorId: widget.story.creatorId!,
                                          ),
                                        ),
                                      ),
                                child: Text(
                                  widget.story.creatorName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              CreatorVerifiedTick(
                                creatorId: widget.story.creatorId,
                                size: 16,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            story.synopsisFor(language),
                            maxLines: _isSynopsisExpanded ? 10 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (story.isCompleted
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF22C55E))
                                  .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          story.isCompleted ? 'Ended' : 'Ongoing',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: story.isCompleted
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF22C55E),
                          ),
                        ),
                      ),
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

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
                  if (chapters.any(
                    (c) =>
                        unlockRepository.isLocked(story, language, c) ||
                        unlockRepository.isUnlockedByReader(story, language, c),
                  )) ...[
                    const SizedBox(height: 10),
                    _unlockLegend(story),
                  ],
                ],
              ),
            ),
          ),
          // 3. Webtoon-Style Episode List Cards
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final chapterNum = chapters[index];
              final bool isImageChapter = story.isImageChapter(chapterNum);

              final isRead = _isRead(story, language, chapterNum);
              return Opacity(
                opacity: isRead ? 0.45 : 1,
                child: InkWell(
                  onTap: () =>
                      _openChapter(chapterNum, isImageChapter, language),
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
                                path:
                                    story
                                        .episodeAt(language, chapterNum)
                                        ?.thumbnailPath ??
                                    story.coverPath,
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
                                story.episodeAt(language, chapterNum)?.title ??
                                    '$storyunit $chapterNum',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _episodeSubtitle(story, language, chapterNum),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (unlockRepository.isLocked(
                          story,
                          language,
                          chapterNum,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Icon(
                              Icons.lock_outline_rounded,
                              size: 16,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        _episodeTrailing(story, language, chapterNum),
                      ],
                    ),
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
