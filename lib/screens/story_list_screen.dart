import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/story_list_tile.dart';
import 'story_details_screen.dart';

/// Vertical list of stories for a "See all" section on Home.
class StoryListScreen extends StatelessWidget {
  final String title;
  final List<Story> stories;
  final bool showType;

  const StoryListScreen({
    super.key,
    required this.title,
    required this.stories,
    this.showType = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          title,
          style: AppTextStyles.screenTitle.copyWith(fontSize: 21),
        ),
      ),
      body: stories.isEmpty
          ? Center(
              child: Text(
                'No stories yet',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: stories.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: Colors.white.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final s = stories[index];
                return StoryListTile(
                  story: s,
                  showType: showType,
                  showLanguages: true,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoryDetailsScreen(story: s),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
