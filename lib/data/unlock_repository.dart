import 'package:flutter/foundation.dart';

import '../models/story_model.dart';
import 'wallet_repository.dart';

const int freeEpisodesAll = 5; // every series: episodes 1 to 5 free
const int freeEpisodesCompleted = 10; // completed series: episodes 1 to 10 free
const int ongoingWaitStepDays = 7; // ongoing: 7, 14, 21... days after publish
const int completedCoinPrice = 5;
const int ongoingCoinPrice = 10;
const int maxOngoingAdsPerDay = 3; // per series, per day
const int ongoingAdWindow =
    3; // ongoing: ad icons on the next 3 locked episodes

enum AdState { none, inactive, active }

/// Unlocks are per language: "storyId|language|episode".
class UnlockRepository extends ChangeNotifier {
  final Set<String> _unlocked = {};
  final Map<String, int> _adsToday = {}; // "storyId|date" -> ads watched

  String _key(String storyId, String language, int episode) =>
      '$storyId|$language|$episode';

  String _dayKey(String storyId) {
    final now = DateTime.now();
    return '$storyId|${now.year}-${now.month}-${now.day}';
  }

  // ---------- Free rules ----------

  /// When an ongoing episode becomes free by waiting, in this language.
  DateTime freeAt(Story story, String language, int episode) {
    final waitDays = ongoingWaitStepDays * (episode - freeEpisodesAll);
    return story
        .releaseDate(episode, language: language)
        .add(Duration(days: waitDays));
  }

  bool isFree(Story story, String language, int episode) {
    if (_unlocked.contains(_key(story.id, language, episode))) return true;
    if (episode <= freeEpisodesAll) return true;
    if (story.isOngoing) {
      return DateTime.now().isAfter(freeAt(story, language, episode));
    }
    return episode <= freeEpisodesCompleted;
  }

  bool isLocked(Story story, String language, int episode) =>
      !isFree(story, language, episode);

  /// True if the reader paid (coins or ad) to unlock this episode in this language.
  bool isUnlockedByReader(Story story, String language, int episode) =>
      _unlocked.contains(_key(story.id, language, episode));

  /// Days left until an ongoing episode becomes free by waiting.
  int daysUntilFree(Story story, String language, int episode) {
    final left = freeAt(story, language, episode).difference(DateTime.now());
    return left.isNegative ? 0 : (left.inHours / 24).ceil();
  }

  /// "Free in 5 days" for ongoing episodes still waiting, otherwise null.
  String? freeInLabel(Story story, String language, int episode) {
    if (!story.isOngoing || isFree(story, language, episode)) return null;
    final days = daysUntilFree(story, language, episode);
    if (days <= 0) return null;
    return 'Free in $days day${days > 1 ? 's' : ''}';
  }

  // ---------- Prices and ad limits ----------

  int coinPrice(Story story) =>
      story.isOngoing ? ongoingCoinPrice : completedCoinPrice;

  /// Ad unlocks left today for this series. null means unlimited.
  int? adsLeftToday(Story story) {
    if (!story.isOngoing) return null;
    return maxOngoingAdsPerDay - (_adsToday[_dayKey(story.id)] ?? 0);
  }

  // ---------- Order and ad icons ----------

  /// Ads unlock in order within a language: episode N needs N-1 free or unlocked.
  bool isPrevEpisodeOpen(Story story, String language, int episode) =>
      episode <= 1 || !isLocked(story, language, episode - 1);

  /// Ongoing series: only the first 3 locked episodes get an ad icon.
  /// Completed series: every locked episode is in the window.
  bool isInAdWindow(Story story, String language, int episode) {
    if (!story.isOngoing) return true;
    var lockedSeen = 0;
    for (var e = 1; e <= story.chaptersFor(language); e++) {
      if (!isLocked(story, language, e)) continue;
      lockedSeen++;
      if (e == episode) return true;
      if (lockedSeen >= ongoingAdWindow) return false;
    }
    return false;
  }

  bool canUseAd(Story story, String language, int episode) {
    if (!story.adsEnabled) return false;
    if (!isPrevEpisodeOpen(story, language, episode)) return false;
    final left = adsLeftToday(story);
    return left == null || left > 0;
  }

  AdState adIconState(Story story, String language, int episode) {
    if (!story.adsEnabled) return AdState.none;
    if (!isLocked(story, language, episode)) return AdState.none;
    if (!isInAdWindow(story, language, episode)) return AdState.none;
    return canUseAd(story, language, episode)
        ? AdState.active
        : AdState.inactive;
  }

  // ---------- Unlocking ----------

  /// Coins work in any order and are not limited by the ad rules.
  bool unlockWithCoins(Story story, String language, int episode) {
    if (!isLocked(story, language, episode)) return true;
    if (!walletRepository.spendCoins(coinPrice(story))) return false;
    _unlocked.add(_key(story.id, language, episode));
    notifyListeners();
    return true;
  }

  /// Call only after a rewarded ad finishes.
  bool unlockWithAd(Story story, String language, int episode) {
    if (!canUseAd(story, language, episode)) return false;
    if (story.isOngoing) {
      final k = _dayKey(story.id);
      _adsToday[k] = (_adsToday[k] ?? 0) + 1;
    }
    _unlocked.add(_key(story.id, language, episode));
    notifyListeners();
    return true;
  }

  // ---------- Library helpers ----------

  /// Series with at least one reader-unlocked episode.
  Set<String> get unlockedStoryIds =>
      _unlocked.map((k) => k.split('|').first).toSet();

  /// Unlocked "language|episode" entries for one series.
  /// The Library uses `.length` on this, so the count covers all languages.
  Set<String> unlockedEpisodes(String storyId) {
    final prefix = '$storyId|';
    return _unlocked
        .where((k) => k.startsWith(prefix))
        .map((k) => k.substring(prefix.length))
        .toSet();
  }

  /// Removes all reader unlocks for one series, in every language.
  void clearStory(String storyId) {
    _unlocked.removeWhere((k) => k.startsWith('$storyId|'));
    notifyListeners();
  }
}

final unlockRepository = UnlockRepository();
