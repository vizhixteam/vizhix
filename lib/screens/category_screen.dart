import 'package:flutter/material.dart';
import 'package:novics/screens/story_details_screen.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AllComicsScreen extends StatefulWidget {
  final String initialCategory;

  const AllComicsScreen({super.key, this.initialCategory = 'All'});

  @override
  State<AllComicsScreen> createState() => _AllComicScreenState();
}

class _AllComicScreenState extends State<AllComicsScreen> {
  late String _selectedCategory;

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
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    // Shows ALL matching comics (no 15-item cap here).
    // Copy the list before sorting so the global dummyComics list isn't reordered.
    final List<Story> allStories = [...dummyNovels, ...dummyComics];
    final filteredTopics =
        (_selectedCategory == 'All'
              ? allStories
              : allStories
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

          // Full 3-Column Scrollable Grid of Every Matching Book
          Expanded(
            child: filteredTopics.isEmpty
                ? Center(
                    child: Text(
                      'No results found in $_selectedCategory',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredTopics.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 108,
                          mainAxisSpacing: 10.4,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 215,
                        ),
                    itemBuilder: (context, index) {
                      final topic = filteredTopics[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoryDetailsScreen(story: topic),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: 158,
                                    color: AppColors.surface,
                                    child: Image.asset(
                                      topic.coverPath,
                                      fit: BoxFit.cover,
                                      cacheWidth: 360,
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Builder(
                                      builder: (context) {
                                        final Color badgeColor = topic.isComic
                                            ? Colors.pinkAccent
                                            : Colors.amber;
                                        final String badgeLabel = topic.isComic
                                            ? 'Comic'
                                            : 'Novel';

                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: badgeColor,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            badgeLabel,
                                            style: TextStyle(
                                              color: topic.isComic
                                                  ? Colors.white
                                                  : Colors.black,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 6),
                            Text(
                              topic.title,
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
                              topic.genre.join(' / '),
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
