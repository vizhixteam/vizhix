import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/story_list_tile.dart';
import 'story_details_screen.dart';

const int _maxRankingItems = 30;

/// Ranked list for Trending and Popular, up to 30 stories.
class RankingListScreen extends StatelessWidget {
  final String title;
  final List<Story> stories;
  final bool byWeeklyReads; // Trending counts weekly reads, Popular total reads
  final bool showType; // true when the type pill is All

  const RankingListScreen({
    super.key,
    required this.title,
    required this.stories,
    this.byWeeklyReads = false,
    this.showType = false,
  });

  @override
  Widget build(BuildContext context) {
    final list = stories.take(_maxRankingItems).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          title,
          style: AppTextStyles.screenTitle.copyWith(fontSize: 21),
        ),
      ),
      body: list.isEmpty
          ? Center(
              child: Text(
                'No stories yet',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: list.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: Colors.white.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final s = list[index];
                return StoryListTile(
                  story: s,
                  rank: index + 1,
                  showType: showType,
                  views: byWeeklyReads ? s.weeklyReads : s.totalReads,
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
