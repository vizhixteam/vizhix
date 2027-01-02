// Flutter and ads
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// Config, data and models
import '../config/ad_ids.dart';
import '../data/language_progress_repository.dart';
import '../data/library_repository.dart';
import '../data/story_repository.dart';
import '../models/story_model.dart';

// Theme and shared widgets
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/ranking.dart';
import '../widgets/app_image.dart';
import '../widgets/novics_banner_ad.dart';

// Screens this file opens
import 'category_screen.dart';
import 'notifications_screen.dart';
import 'ranking_list_screen.dart';
import 'story_details_screen.dart';
import 'story_list_screen.dart';
import 'story_reader_screen.dart';
import 'store_screen.dart';
import '../widgets/read_button.dart';

/// Newest series first, by creation date.
int _newestFirst(Story a, Story b) =>
    (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));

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

  // Series with an unfinished language, most recently read first (max 5).
  List<Story> get _continueReading {
    DateTime lastRead(Story s) =>
        languageProgressRepository.lastReadAt(s.id) ?? DateTime(2000);

    final stories =
        storyRepository
            .all()
            .where(languageProgressRepository.isReading)
            .toList()
          ..sort((a, b) => lastRead(b).compareTo(lastRead(a)));

    return stories.take(5).toList();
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
    final List<Story> allStories = storyRepository.all();
    // 2. Filter by top pill: 'All', 'Novels' (!isComic), or 'Comics' (isComic)
    final List<Story> typeFilteredStories = _selectedBookType == 'All'
        ? allStories
        : _selectedBookType == 'Novels'
        ? allStories.where((s) => !s.isComic).toList()
        : allStories.where((s) => s.isComic).toList();

    final categories = _availableCategories(typeFilteredStories);

    // 3. Trending and Popular
    final trendingStories = sortByTrend(typeFilteredStories);
    final popularStories = sortByPopular(typeFilteredStories);

    // 4. Newly Released: series created in the last 10 days.
    //    The row shows only these. See all shows every series, newest first.
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    // Latest Episodes: the newest published episodes, one per series.
    // Used when no series is newly released.
    final recentlyUpdated = [...typeFilteredStories]
      ..sort((a, b) => _latestEpisodeDate(b).compareTo(_latestEpisodeDate(a)));
    final allNewlyReleased = [...typeFilteredStories]..sort(_newestFirst);
    final newlyReleasedStories = allNewlyReleased
        .where((s) => (s.createdAt ?? DateTime(2000)).isAfter(cutoff))
        .toList();

    // 5. Categories: genre filter, ranked by the shared score
    final categoryBase = _selectedCategory == 'All'
        ? typeFilteredStories
        : typeFilteredStories
              .where((s) => s.genre.contains(_selectedCategory))
              .toList();
    final categoryFilteredStories = rankByScore(categoryBase);

    // 6. You May Also Like: stories outside the top 15 of Trending and Popular
    final topIds = <String>{
      for (final s in trendingStories.take(15)) s.id,
      for (final s in popularStories.take(15)) s.id,
    };
    final youMayAlsoLike = rankByScore(
      typeFilteredStories.where((s) => !topIds.contains(s.id)).toList(),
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
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView(
          cacheExtent: 1200,
          children: [
            // Continue Reading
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

            // Trending (ranking screen)
            _buildSectionHeader(
              'Trending',
              onSeeAllTap: () => _openRanking(
                'Trending',
                trendingStories,
                byWeeklyReads: true,
              ),
            ),
            _buildStoryRow(stories: trendingStories),

            // Popular (ranking screen)
            _buildSectionHeader(
              'Popular',
              onSeeAllTap: () => _openRanking('Popular', popularStories),
            ),
            _buildStoryRow(stories: popularStories),

            // Newly Released: hidden when no series is from the last 10 days
            if (newlyReleasedStories.isNotEmpty) ...[
              _buildSectionHeader(
                'Newly Released',
                onSeeAllTap: () =>
                    _openList('Newly Released', newlyReleasedStories),
              ),
              _buildStoryRow(stories: newlyReleasedStories),
            ] else if (recentlyUpdated.isNotEmpty) ...[
              _buildSectionHeader(
                'Recently Updated',
                onSeeAllTap: () =>
                    _openList('Recently Updated', recentlyUpdated),
              ),
              _buildStoryRow(stories: recentlyUpdated),
            ],

            // Banner Ad 1
            KeepAliveBannerAd(
              adChild: NovicsBannerAd(
                adUnitId: AdIds.homeBanner,
                fixedSize: AdSize.banner,
              ),
            ),

            // Categories: genre pills and a 3x3 preview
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
                  return _categoryButton(
                    category,
                    _selectedCategory == category,
                  );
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

            // You May Also Like (hidden when there is nothing to show)
            if (youMayAlsoLike.isNotEmpty) ...[
              _buildSectionHeader('You May Also Like'),
              _buildStoryGrid(stories: youMayAlsoLike),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    await Future.wait([
      storyRepository.load().catchError(
        (Object e) => debugPrint('Story refresh failed: $e'),
      ),
      languageProgressRepository.load(),
      libraryRepository.load().catchError(
        (Object e) => debugPrint('Library refresh failed: $e'),
      ),
    ]);
    if (mounted) setState(() {});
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

  Widget _buildContinueReadingCard(Story story) {
    final spot = languageProgressRepository.readingSpot(story);
    if (spot == null) return const SizedBox.shrink();

    final String tagText = story.isComic ? 'Comic' : 'Novel';
    final String unit = story.isComic ? 'Ep' : 'Ch';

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
                      story.titleFor(spot.language),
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
                      '$tagText • $unit ${spot.chapter} / ${spot.total} • ${spot.language}',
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
                        value: spot.progress,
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
              ReadButton(onTap: () => _openReader(story, spot)),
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

  void _openReader(Story story, ReadingSpot spot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: story,
          chapterNumber: spot.chapter,
          isImageChapter: story.isImageChapter(spot.chapter),
          startPercent: spot.percent,
          language: spot.language,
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

  /// The date of a series' most recent episode.
  DateTime _latestEpisodeDate(Story s) {
    final lang = s.defaultLanguage;
    final count = s.chaptersFor(lang);
    return count == 0
        ? (s.createdAt ?? DateTime(2000))
        : s.releaseDate(count, language: lang);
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
