import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../utils/count_format.dart';
import 'app_image.dart';

const Color rankGold = Color(0xFFFFC83D);
const Color rankSilver = Color(0xFFC0C0C0);
const Color rankBronze = Color(0xFFCD7F32);

Color rankColor(int rank) {
  switch (rank) {
    case 1:
      return rankGold;
    case 2:
      return rankSilver;
    case 3:
      return rankBronze;
    default:
      return AppColors.primaryText;
  }
}

/// One row in a story list: optional rank, big cover, title, genres, views and a synopsis.
class StoryListTile extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;
  final bool showType;
  final int? rank; // shown on the left when set (rankings only)
  final int? views; // overrides totalReads, e.g. weekly reads for Trending
  final bool showLanguages;

  const StoryListTile({
    super.key,
    required this.story,
    required this.onTap,
    this.showType = false,
    this.rank,
    this.views,
    this.showLanguages = false,
  });

  @override
  Widget build(BuildContext context) {
    final rankValue = rank;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rankValue != null) ...[
              SizedBox(
                width: 32,
                height: 140,
                child: Center(
                  child: Text(
                    '$rankValue',
                    style: TextStyle(
                      fontSize: rankValue <= 3 ? 22 : 18,
                      fontWeight: FontWeight.bold,
                      color: rankColor(rankValue),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AppImage(
                path: story.coverPath,
                width: 100,
                height: 140,
                cacheWidth: 300,
                compact: true,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    showType
                        ? '${story.isComic ? 'Comic' : 'Novel'} • ${story.primaryGenre}'
                        : story.genre.join(' / '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  if (showLanguages && story.hasMultipleLanguages) ...[
                    const SizedBox(height: 2),
                    Text(
                      story.languageLine(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    '${formatCount(views ?? story.totalReads)} views',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    story.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
