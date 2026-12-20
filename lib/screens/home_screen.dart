import 'dart:math';

import 'package:flutter/material.dart';

import '../config/ad_ids.dart';
import '../data/library_repository.dart';
import '../models/library_entry.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import 'category_screen.dart';
import '../theme/app_text_styles.dart';
import '../widgets/novics_banner_ad.dart';
import 'story_details_screen.dart';
import 'story_reader_screen.dart';
import '../widgets/app_image.dart';
import 'notifications_screen.dart';
import 'store_screen.dart';
import 'story_list_screen.dart';
import 'ranking_list_screen.dart';

import 'package:google_mobile_ads/google_mobile_ads.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedBookType = 'All';
  String _selectedCategory = 'All';

  final List<String> _bookTypes = ['All', 'Novels', 'Comics'];

  List<String> _availableCategories(List<Story> stories) {
    final counts = <String, int>{};
    for (final s in stories) {
      for (final g in s.genre) {
        counts[g] = (counts[g] ?? 0) + 1;
      }
    }

    final sorted = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    return ['All', ...sorted];
  }

  /// "You May Also Like" score, 0 to 1 (higher is shown first).
  /// 50% weekly reads (momentum), 30% total reads (popularity),
  /// 20% freshness (full bonus for 30 days, fading to 0 by 365 days).
  /// Reads use a log scale so one huge series can't hide the rest.
  List<Story> _youMayAlsoLike(
    List<Story> typeFiltered,
    List<Story> trending,
    List<Story> popular,
  ) {
    final topIds = <String>{
      for (final s in trending.take(15)) s.id,
      for (final s in popular.take(15)) s.id,
    };

    final candidates = typeFiltered
        .where((s) => !topIds.contains(s.id))
        .toList();
    if (candidates.isEmpty) return candidates;

    final now = DateTime.now();

    final maxWeekly = candidates.fold<int>(
      0,
      (m, s) => s.weeklyReads > m ? s.weeklyReads : m,
    );
    final maxTotal = candidates.fold<int>(
      0,
      (m, s) => s.totalReads > m ? s.totalReads : m,
    );

    double logNorm(int value, int maxValue) {
      if (maxValue <= 0) return 0;
      return log(1 + value) / log(1 + maxValue);
    }

    double freshness(Story s) {
      final created = s.createdAt ?? now.subtract(const Duration(days: 365));
      final days = now.difference(created).inDays;
      if (days <= 30) return 1;
      if (days >= 365) return 0;
      return 1 - (days - 30) / (365 - 30);
    }

    double score(Story s) =>
        0.5 * logNorm(s.weeklyReads, maxWeekly) +
        0.3 * logNorm(s.totalReads, maxTotal) +
        0.2 * freshness(s);

    candidates.sort((a, b) => score(b).compareTo(score(a)));
    return candidates;
  }

  // Series the reader is in the middle of, most recently read first.
  List<LibraryEntry> get _continueReading {
    final reading = libraryRepository.entries.where((e) => e.isReading).toList()
      ..sort(
        (a, b) => (b.lastReadAt ?? DateTime(2000)).compareTo(
          a.lastReadAt ?? DateTime(2000),
        ),
      );
    return reading.take(10).toList();
  }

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

  @override
  Widget build(BuildContext context) {
    // 1. Combine Novels & Comics into one master list
    final List<Story> allStories = [...dummyNovels, ...dummyComics];

    // 2. Filter by top pill: 'All', 'Novels' (!isComic), or 'Comics' (isComic)
    final List<Story> typeFilteredStories = _selectedBookType == 'All'
        ? allStories
        : _selectedBookType == 'Novels'
        ? allStories.where((s) => !s.isComic).toList()
        : allStories.where((s) => s.isComic).toList();

    final categories = _availableCategories(typeFilteredStories);

    // 3. Sort sections automatically
    final newlyReleasedStories = [...typeFilteredStories]
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );

    final trendingStories = [...typeFilteredStories]
      ..sort((a, b) => b.weeklyReads.compareTo(a.weeklyReads));

    final popularStories = [...typeFilteredStories]
      ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    // 4. Filter by category, most read first
    final categoryBase = _selectedCategory == 'All'
        ? typeFilteredStories
        : typeFilteredStories
              .where((s) => s.genre.contains(_selectedCategory))
              .toList();
    final categoryFilteredStories = [...categoryBase]
      ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    // 5. You May Also Like: skips the top 15 of Trending and Popular
    final youMayAlsoLike = _youMayAlsoLike(
      typeFilteredStories,
      trendingStories,
      popularStories,
    );

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
          child: Image.asset(
            'assets/app_icons/novics_icon_transparent.png',
            width: 32,
            height: 32,
          ),
        ),
        titleSpacing: 0,
        title: const Text('Novics', style: AppTextStyles.screenTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Store',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StoreScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'Notifications',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        cacheExtent: 1000,
        children: [
          // Continue Reading (Your horizontal 350px card row)
          if (_continueReading.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(
                left: 16,
                top: 9.6,
                right: 16,
                bottom: 10.4,
              ),
              child: Text(
                'Continue Reading',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _continueReading.length,
                itemBuilder: (context, index) =>
                    _buildContinueReadingCard(_continueReading[index]),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
          ],

          // Top Filter Pills: All | Novels | Comics
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, right: 8),
              itemCount: _bookTypes.length,
              itemBuilder: (context, index) {
                final type = _bookTypes[index];
                return _booksButton(type, _selectedBookType == type);
              },
            ),
          ),

          // Section 1: Trending (Horizontal Row - max 15)
          _buildSectionHeader(
            'Trending',
            onSeeAllTap: () =>
                _openRanking('Trending', trendingStories, byWeeklyReads: true),
          ),
          _buildStoryRow(stories: trendingStories),

          // Section 2: Popular (Horizontal Row - max 15)
          _buildSectionHeader(
            'Popular',
            onSeeAllTap: () => _openRanking('Popular', popularStories),
          ),
          _buildStoryRow(stories: popularStories),

          // Section 3: Newly Released (Horizontal Row - max 15)
          _buildSectionHeader(
            'Newly Released',
            onSeeAllTap: () =>
                _openList('Newly Released', newlyReleasedStories),
          ),
          _buildStoryRow(stories: newlyReleasedStories),

          // Banner Ad 1
          KeepAliveBannerAd(
            adChild: NovicsBannerAd(
              adUnitId: AdIds.homeBanner,
              fixedSize: AdSize.banner,
            ),
          ),

          // Section 4: Category Filter & 3x3 Grid (max 9)
          _buildSectionHeader(
            'Categories',
            onSeeAllTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AllCategoryScreen(
                    initialCategory: _selectedCategory,
                    initialBookType: _selectedBookType,
                  ),
                ),
              );
            },
          ),
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, bottom: 16, right: 8),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return _categoryButton(category, _selectedCategory == category);
              },
            ),
          ),
          _buildStoryGrid(stories: categoryFilteredStories, maxItems: 9),

          // Banner Ad 2
          if (categoryFilteredStories.length > 6)
            KeepAliveBannerAd(
              adChild: NovicsBannerAd(
                adUnitId: AdIds.homeBanner,
                fixedSize: AdSize.banner,
              ),
            ),

          // Section 5: You May Also Like (hidden when there is nothing to show)
          if (youMayAlsoLike.isNotEmpty) ...[
            _buildSectionHeader('You May Also Like'),
            _buildStoryGrid(stories: youMayAlsoLike),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _openList(String title, List<Story> stories) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryListScreen(
          title: title,
          stories: stories,
          showType: _selectedBookType == 'All',
        ),
      ),
    );
  }

  void _openRanking(
    String title,
    List<Story> stories, {
    bool byWeeklyReads = false,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RankingListScreen(
          title: title,
          stories: stories,
          byWeeklyReads: byWeeklyReads,
          showType: _selectedBookType == 'All',
        ),
      ),
    );
  }

  Widget _buildContinueReadingCard(LibraryEntry entry) {
    final story = entry.story;
    final String tagText = story.isComic ? 'Comic' : 'Novel';
    final String unit = story.isComic ? 'Episode' : 'Chapter';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: GestureDetector(
        onTap: () => _openDetails(story),
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AppImage(
                  path: story.coverPath,
                  width: 72,
                  height: 105,
                  cacheWidth: 320,
                  compact: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      story.genre.join(' / '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$tagText • $unit ${entry.currentChapter} / ${entry.totalChapters}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: entry.progress,
                        minHeight: 5,
                        backgroundColor: AppColors.elevatedSurface,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => _openReader(entry),
                child: Container(
                  width: 35,
                  height: 35,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDetails(Story story) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
    );
  }

  void _openReader(LibraryEntry entry) {
    final chapter = (entry.currentChapter == 0 || entry.isCompleted)
        ? 1
        : entry.currentChapter;
    final percent = chapter == entry.currentChapter ? entry.resumePercent : 0.0;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: entry.story,
          chapterNumber: chapter,
          isImageChapter: entry.story.isImageChapter(chapter),
          startPercent: percent,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAllTap}) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10.4,
        bottom: 10.4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (onSeeAllTap != null)
            GestureDetector(
              onTap: onSeeAllTap,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.only(left: 12, top: 2, bottom: 2),
                child: Icon(Icons.arrow_forward_ios, size: 18),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStoryRow({required List<Story> stories}) {
    final rowStories = stories.take(15).toList();

    if (rowStories.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'No stories found for this filter',
            style: TextStyle(color: AppColors.secondaryText),
          ),
        ),
      );
    }

    return SizedBox(
      height: 215,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 8, right: 8),
        itemCount: rowStories.length,
        itemBuilder: (context, index) {
          return _buildHomeCard(story: rowStories[index], isGrid: false);
        },
      ),
    );
  }

  Widget _buildStoryGrid({required List<Story> stories, int? maxItems}) {
    final gridStories = stories.take(maxItems ?? stories.length).toList();

    if (gridStories.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'No stories found for this filter',
            style: TextStyle(color: AppColors.secondaryText),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: gridStories.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 108,
        mainAxisSpacing: 10.4,
        crossAxisSpacing: 12,
        mainAxisExtent: 215,
      ),
      itemBuilder: (context, index) {
        return _buildHomeCard(story: gridStories[index], isGrid: true);
      },
    );
  }

  Widget _buildHomeCard({required Story story, bool isGrid = false}) {
    final String badgeLabel = story.isComic ? 'Comic' : 'Novel';
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
        );
      },
      child: Container(
        width: isGrid ? null : 108,
        margin: isGrid
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Container(
                    width: isGrid ? double.infinity : 108,
                    height: 158,
                    color: AppColors.surface,
                    child: AppImage(
                      path: story.coverPath,
                      width: isGrid ? double.infinity : 108,
                      height: 158,
                      cacheWidth: 360,
                      compact: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              story.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyText.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryText,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2.25),
            if (_selectedBookType == 'All')
              Text(
                '$badgeLabel • ${story.primaryGenre}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              )
            else
              Text(
                story.genre.join(' / '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              ),
          ],
        ),
      ),
    );
  }

  Widget _categoryButton(String title, bool selected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = title;
        });
      },
      child: _buildChipContainer(title, selected),
    );
  }

  Widget _booksButton(String title, bool selected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedBookType = title;
          _selectedCategory = 'All';
        });
      },
      child: _buildChipContainer(title, selected),
    );
  }

  Widget _buildChipContainer(String title, bool selected) {
    return Container(
      height: 36,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? AppColors.pureWhite : AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        title,
        style: AppTextStyles.bodyText.copyWith(
          fontSize: 13,
          color: selected ? AppColors.background : AppColors.primaryText,
        ),
      ),
    );
  }
}
