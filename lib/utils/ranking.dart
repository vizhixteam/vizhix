import 'dart:math';

import '../models/story_model.dart';

int _newest(Story a, Story b) =>
    (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));

/// Trending: trend score, then total reads, then newest.
List<Story> sortByTrend(List<Story> stories) => [...stories]
  ..sort((a, b) {
    final byTrend = b.trendScore.compareTo(a.trendScore);
    if (byTrend != 0) return byTrend;
    final byReads = b.totalReads.compareTo(a.totalReads);
    return byReads != 0 ? byReads : _newest(a, b);
  });

/// Popular: total reads, then trend score, then newest.
List<Story> sortByPopular(List<Story> stories) => [...stories]
  ..sort((a, b) {
    final byReads = b.totalReads.compareTo(a.totalReads);
    if (byReads != 0) return byReads;
    final byTrend = b.trendScore.compareTo(a.trendScore);
    return byTrend != 0 ? byTrend : _newest(a, b);
  });

/// Categories and You May Also Like.
/// 50% trend score, 30% total reads, 20% freshness (full for 30 days,
/// fading to 0 by 365 days). Log scale keeps one huge series from
/// flattening the rest. Ties go to the newest series.
List<Story> rankByScore(List<Story> stories) {
  if (stories.isEmpty) return stories;

  final now = DateTime.now();

  final maxTrend = stories.fold<int>(
    0,
    (m, s) => s.trendScore > m ? s.trendScore : m,
  );
  final maxTotal = stories.fold<int>(
    0,
    (m, s) => s.totalReads > m ? s.totalReads : m,
  );

  double logNorm(int value, int maxValue) {
    if (maxValue <= 0) return 0;
    return log(1 + value) / log(1 + maxValue);
  }

  double freshness(Story s) {
    final created = s.createdAt ?? now.subtract(const Duration(days: 365));
    final days = now.difference(created).inDays;
    if (days <= 30) return 1;
    if (days >= 365) return 0;
    return 1 - (days - 30) / (365 - 30);
  }

  final scores = <Story, double>{
    for (final s in stories)
      s:
          0.5 * logNorm(s.trendScore, maxTrend) +
          0.3 * logNorm(s.totalReads, maxTotal) +
          0.2 * freshness(s),
  };

  return [...stories]..sort((a, b) {
    final byScore = scores[b]!.compareTo(scores[a]!);
    return byScore != 0 ? byScore : _newest(a, b);
  });
}
