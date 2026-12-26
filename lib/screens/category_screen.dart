import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/ranking.dart';
import '../widgets/story_list_tile.dart';
import 'story_details_screen.dart';
import '../data/story_repository.dart';

class AllCategoryScreen extends StatefulWidget {
  final String initialCategory;
  final String initialBookType; // 'All', 'Novels', or 'Comics'

  const AllCategoryScreen({
    super.key,
    this.initialCategory = 'All',
    this.initialBookType = 'All',
  });

  @override
  State<AllCategoryScreen> createState() => _AllCategoryScreenState();
}

class _AllCategoryScreenState extends State<AllCategoryScreen> {
  late String _selectedCategory;
  late String _selectedBookType;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _selectedBookType = widget.initialBookType;
  }

  @override
  Widget build(BuildContext context) {
    final List<Story> allStories = storyRepository.all();
    final List<Story> typeFiltered = _selectedBookType == 'All'
        ? allStories
        : _selectedBookType == 'Novels'
        ? allStories.where((s) => !s.isComic).toList()
        : allStories.where((s) => s.isComic).toList();

    final categories = _availableCategories(typeFiltered);

    final genreStories = _selectedCategory == 'All'
        ? typeFiltered
        : typeFiltered
              .where((s) => s.genre.contains(_selectedCategory))
              .toList();

    // Same ranking as Home (momentum, popularity, freshness). No cap.
    final filteredTopics = rankByScore(genreStories);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Categories',
          style: AppTextStyles.screenTitle.copyWith(fontSize: 21),
        ),
      ),
      body: Column(
        children: [
          // Genre filter pills
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(
                left: 16,
                top: 8,
                bottom: 8,
                right: 8,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = _selectedCategory == category;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = category),
                  child: Container(
                    height: 36,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.pureWhite
                          : AppColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      category,
                      style: AppTextStyles.bodyText.copyWith(
                        fontSize: 13,
                        color: isSelected
                            ? AppColors.background
                            : AppColors.primaryText,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Every matching series, ranked, with no limit
          Expanded(
            child: filteredTopics.isEmpty
                ? Center(
                    child: Text(
                      'No results found in $_selectedCategory',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filteredTopics.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    itemBuilder: (context, index) {
                      final topic = filteredTopics[index];
                      return StoryListTile(
                        story: topic,
                        showType: _selectedBookType == 'All',
                        showLanguages: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StoryDetailsScreen(story: topic),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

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
}
