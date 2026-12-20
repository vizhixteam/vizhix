import 'package:flutter/material.dart';
import 'package:novics/screens/story_details_screen.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_image.dart';
import '../widgets/story_list_tile.dart';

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
    // Shows ALL matching comics (no 15-item cap here).
    // Copy the list before sorting so the global dummyComics list isn't reordered.
    final List<Story> allStories = [...dummyNovels, ...dummyComics];

    final List<Story> typeFiltered = _selectedBookType == 'All'
        ? allStories
        : _selectedBookType == 'Novels'
        ? allStories.where((s) => !s.isComic).toList()
        : allStories.where((s) => s.isComic).toList();

    final categories = _availableCategories(typeFiltered);

    final filteredTopics =
        (_selectedCategory == 'All'
              ? typeFiltered
              : typeFiltered
                    .where((s) => s.genre.contains(_selectedCategory))
                    .toList())
          ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Categories',
          style: AppTextStyles.screenTitle.copyWith(fontSize: 21),
        ),
      ),
      body: Column(
        children: [
          // Genre Filter Pills at the Top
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

          // Full 3-Column Scrollable Grid of Every Matching Book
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
