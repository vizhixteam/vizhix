import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Share of an episode that counts as a read for the streak.
const double streakReadThreshold = 0.5;

const String _streakKey = 'streak_days';

class StreakRepository extends ChangeNotifier {
  final Set<String> _days = {}; // "yyyy-mm-dd" for each day with a read

  /// Loads saved days. Call once at app start.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _days.addAll(prefs.getStringList(_streakKey) ?? []);
  }

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// The date n days before today (0 = today).
  static DateTime daysAgo(int n) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - n);
  }

  bool get readToday => _days.contains(_key(daysAgo(0)));

  /// Days in a row ending today. If today isn't read yet, the streak
  /// still counts from yesterday, so it isn't broken until the day ends.
  int get currentStreak {
    var n = readToday ? 0 : 1;
    var count = 0;
    while (_days.contains(_key(daysAgo(n)))) {
      count++;
      n++;
    }
    return count;
  }

  /// The last 7 days, oldest first. True means the reader read that day.
  List<bool> get last7 => [
    for (var n = 6; n >= 0; n--) _days.contains(_key(daysAgo(n))),
  ];

  /// Call when a reader reaches the threshold in an episode.
  Future<void> recordRead() async {
    if (readToday) return;
    _days.add(_key(daysAgo(0)));
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_streakKey, _days.toList());
  }
}

final streakRepository = StreakRepository();
