import 'dart:math';

import '../models/story_model.dart';

/// Shared "best to read" score, 0 to 1 (higher is shown first).
/// 50% weekly reads (momentum), 30% total reads (popularity),
/// 20% freshness (full bonus for 30 days, fading to 0 by 365 days).
/// Reads use a log scale so one huge series can't hide the rest.
List<Story> rankByScore(List<Story> stories) {
  if (stories.isEmpty) return stories;

  final now = DateTime.now();

  final maxWeekly = stories.fold<int>(
    0,
    (m, s) => s.weeklyReads > m ? s.weeklyReads : m,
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

  double score(Story s) =>
      0.5 * logNorm(s.weeklyReads, maxWeekly) +
      0.3 * logNorm(s.totalReads, maxTotal) +
      0.2 * freshness(s);

  return [...stories]..sort((a, b) => score(b).compareTo(score(a)));
}
