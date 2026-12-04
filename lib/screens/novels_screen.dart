import 'package:flutter/material.dart';
import 'package:novics/screens/story_details_screen.dart';

import '../models/story_model.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_colors.dart';
import 'all_novels_screen.dart';

class NovelsScreen extends StatefulWidget {
  const NovelsScreen({super.key});

  @override
  State<NovelsScreen> createState() => _NovelsScreenState();
}

class _NovelsScreenState extends State<NovelsScreen> {
  String _selectedBookType = 'All';
  String _selectedCategory = 'All';

  final List<String> _bookTypes = [
    'All',
    'Web Novels',
    'Light Novels',
    'Standard Novels',
    'Short Stories',
  ];

  final List<String> _categories = [
    'All',
    'Fantasy',
    'Romance',
    'Sci-Fi',
    'Adventure',
    'Thriller',
    'Action',
    'Comedy',
    'Horror',
    'Historical',
  ];

  @override
  Widget build(BuildContext context) {
    // 1. Filters by the top Book type bubble
    final typeFilteredNovels = _selectedBookType == 'All'
        ? dummyNovels
        : dummyNovels.where((s) => s.type == _selectedBookType).toList();

    // 2. Filters by both Book type and Category bubble
    final categoryFilteredNovels =
        (_selectedCategory == 'All'
              ? typeFilteredNovels
              : typeFilteredNovels
                    .where((s) => s.genre == _selectedCategory)
                    .toList())
          ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    final newlyReleasedNovels = [...typeFilteredNovels]
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );

    final trendingNovels = [...typeFilteredNovels]
      ..sort((a, b) => b.weeklyReads.compareTo(a.weeklyReads));

    final popularNovels = [...typeFilteredNovels]
      ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Novels', style: AppTextStyles.screenTitle),
      ),
      body: ListView(
        children: [
          // Book Type Filter Pills
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, top: 8, right: 8),
              itemCount: _bookTypes.length,
              itemBuilder: (context, index) {
                final type = _bookTypes[index];
                return _bookButton(type, _selectedBookType == type);
              },
            ),
          ),

          // Section 1: Newly Released
          _buildSectionHeader('Newly Released'),
          _buildStoryRow(stories: newlyReleasedNovels),

          // Section 2: Trending
          _buildSectionHeader('Trending'),
          _buildStoryRow(stories: trendingNovels),

          // Section 3: Popular
          _buildSectionHeader('Popular'),
          _buildStoryRow(stories: popularNovels),

          const SizedBox(height: 16),
          _buildBannerAdPlaceholder(),

          // Section 4: Category Filter & Rows
          _buildSectionHeader(
            'Category',
            onSeeAllTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AllNovelsScreen(initialCategory: _selectedCategory),
                ),
              );
            },
          ),
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, bottom: 16, right: 8),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return _categoryButton(category, _selectedCategory == category);
              },
            ),
          ),
          _buildStoryGrid(stories: categoryFilteredNovels, maxItems: 9),

          const SizedBox(height: 16),
          _buildBannerAdPlaceholder(),

          // Section 5: You May Also Like
          _buildSectionHeader('You May Also Like'),
          _buildStoryGrid(stories: typeFilteredNovels, maxItems: 15),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAllTap}) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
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

  Widget _buildStoryRow({
    required List<Story> stories,
    double bottomPadding = 0,
    String? tagLabel,
  }) {
    final rowStories = stories.take(15).toList();
    if (rowStories.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'No novels found for this filter',
            style: TextStyle(color: AppColors.secondaryText),
          ),
        ),
      );
    }
    return SizedBox(
      height: 232 + bottomPadding,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.only(left: 8, right: 8, bottom: bottomPadding),
        itemCount: rowStories.length,
        itemBuilder: (context, index) {
          final story = rowStories[index];
          return _buildNovelCard(
            story: story,
            tagLabel: tagLabel,
            isGrid: false,
          );
        },
      ),
    );
  }

  Widget _buildStoryGrid({required List<Story> stories, int maxItems = 15}) {
    final gridStories = stories.take(maxItems).toList();

    if (gridStories.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'No novels found for this filter',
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
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16,
        crossAxisSpacing: 12,
        mainAxisExtent: 232,
      ),
      itemBuilder: (context, index) {
        final story = gridStories[index];
        return _buildNovelCard(story: story, isGrid: true);
      },
    );
  }

  Widget _buildNovelCard({
    required Story story,
    String? tagLabel,
    bool isGrid = false,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
        );
      },
      child: Container(
        width: isGrid ? null : 120,
        margin: isGrid
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Cover Image Box
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Container(
                    width: isGrid ? double.infinity : 120,
                    height: 175,
                    color: AppColors.surface,
                    child: Image.asset(
                      story.coverPath,
                      fit: BoxFit.cover,
                      cacheWidth: 360,
                    ),
                  ),
                  // Optional Amber Badge in top-left corner
                  if (tagLabel != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.novels,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tagLabel,
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // 2. Story Title Below Card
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

            const SizedBox(height: 3),

            // 3. Genre / Chapter Subtitle
            Text(
              '${story.genre} • ${story.type}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerAdPlaceholder() {
    return SizedBox(
      height: 90,
      width: double.infinity,
      child: Center(
        child: Text(
          'Banner Ad Placeholder',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      ),
    );
  }

  Widget _bookButton(String type, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedBookType = type;
        });
      },
      child: _buildChipContainer(type, isSelected),
    );
  }

  Widget _categoryButton(String category, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = category;
        });
      },
      child: _buildChipContainer(category, isSelected),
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
