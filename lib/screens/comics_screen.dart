import 'package:flutter/material.dart';
import 'package:novics/screens/story_details_screen.dart';

import '../models/story_model.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_colors.dart';

class ComicsScreen extends StatefulWidget {
  const ComicsScreen({super.key});

  @override
  State<ComicsScreen> createState() => _ComicsScreenState();
}

class _ComicsScreenState extends State<ComicsScreen> {
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Action',
    'Fantasy',
    'Romance',
    'Comedy',
    'Slice of Life',
    'Sci-Fi',
    'Horror',
    'Thriller',
  ];

  @override
  Widget build(BuildContext context) {
    // 1. Filters by both Book type and Category bubble
    // Filters comics by the selected category (genre) bubble
        // Filters comics by the selected genre pill
    final categoryFilteredComics = _selectedCategory == 'All'
        ? dummyComics
        : dummyComics
            .where((s) => s.genre.contains(_selectedCategory))
            .toList();
    final newlyReleasedComics = [...categoryFilteredComics]
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );

    final trendingComics = [...categoryFilteredComics]
      ..sort((a, b) => b.weeklyReads.compareTo(a.weeklyReads));

    final popularComics = [...categoryFilteredComics]
      ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comics', style: AppTextStyles.screenTitle),
      ),
      body: ListView(
        children: [
          // Category Filter Pills
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, top: 8, right: 8),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                return _categoryButton(category, _selectedCategory == category);
              },
            ),
          ),

          // Section 1: Trending
          _buildSectionHeader('Trending'),
          _buildStoryRow(stories: trendingComics),

          // Section 2: Popular
          _buildSectionHeader('Popular'),
          _buildStoryRow(stories: popularComics),

          // Section 3: Newly Released
          _buildSectionHeader('Newly Released'),
          _buildStoryRow(stories: newlyReleasedComics),

          const SizedBox(height: 16),
          _buildBannerAdPlaceholder(),

          // Section 5: You May Also Like
          _buildSectionHeader('You May Also Like'),
          _buildStoryGrid(stories: popularComics),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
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
            'No comics found for this filter',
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
          return _buildComicCard(story: rowStories[index], isGrid: false);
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
            'No comics found for this filter',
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
        return _buildComicCard(story: gridStories[index], isGrid: true);
      },
    );
  }

  Widget _buildComicCard({required Story story, bool isGrid = false}) {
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
            // 1. Cover Image Box
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: isGrid ? double.infinity : 108,
                height: 158,
                color: AppColors.surface,
                child: Image.asset(
                  story.coverPath,
                  fit: BoxFit.cover,
                  cacheWidth: 360,
                ),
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

            const SizedBox(height: 2.25),

            // 3. Genre subtitle
                        // 3. Genre subtitle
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

  Widget _buildBannerAdPlaceholder() {
    return const SizedBox(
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
