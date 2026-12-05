import 'package:flutter/material.dart';
import 'package:novics/screens/story_details_screen.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AllNovelsScreen extends StatefulWidget {
  final String initialCategory;

  const AllNovelsScreen({super.key, this.initialCategory = 'All'});

  @override
  State<AllNovelsScreen> createState() => _AllNovelsScreenState();
}

class _AllNovelsScreenState extends State<AllNovelsScreen> {
  late String _selectedCategory;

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
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    // Shows ALL matching novels (no 15-item cap here).
    // Copy the list before sorting so the global dummyNovels list isn't reordered.
    final filteredNovels =
        (_selectedCategory == 'All'
              ? [...dummyNovels]
              : dummyNovels.where((s) => s.genre == _selectedCategory).toList())
          ..sort((a, b) => b.totalReads.compareTo(a.totalReads));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'All Novels',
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
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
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

          // Scrollable Grid of Every Matching Novel
          Expanded(
            child: filteredNovels.isEmpty
                ? Center(
                    child: Text(
                      'No novels found in $_selectedCategory',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredNovels.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 108,
                          mainAxisSpacing: 10.4,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 215,
                        ),
                    itemBuilder: (context, index) {
                      final story = filteredNovels[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoryDetailsScreen(story: story),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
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
                            Text(
                              '${story.genre} • ${story.type}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}