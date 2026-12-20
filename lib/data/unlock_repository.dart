import 'package:flutter/foundation.dart';

import '../models/story_model.dart';
import 'wallet_repository.dart';

const int freeEpisodesAll = 5; // every series: episodes 1 to 5 free
const int freeEpisodesCompleted = 10; // completed series: episodes 1 to 10 free
const int ongoingWaitStepDays = 7; // ongoing: 7, 14, 21... days after upload
const int completedCoinPrice = 5;
const int ongoingCoinPrice = 10;
const int maxOngoingAdsPerDay = 3; // per series, per day
const int ongoingAdWindow =
    3; // ongoing: ad icons on the next 3 locked episodes

enum AdState { none, inactive, active }

class UnlockRepository extends ChangeNotifier {
  final Set<String> _unlocked = {}; // "storyId:episode" paid or ad unlocks
  final Map<String, int> _adsToday = {}; // "storyId:date" -> ads watched

  String _key(String storyId, int episode) => '$storyId:$episode';

  String _dayKey(String storyId) {
    final now = DateTime.now();
    return '$storyId:${now.year}-${now.month}-${now.day}';
  }

  /// When an ongoing episode becomes free by waiting.
  DateTime freeAt(Story story, int episode) {
    final waitDays = ongoingWaitStepDays * (episode - freeEpisodesAll);
    return story.releaseDate(episode).add(Duration(days: waitDays));
  }

  /// The date an episode is free from. For ongoing episodes waiting
  /// their turn, this is the end of the wait. Otherwise it's the release date.
  DateTime freeDate(Story story, int episode) {
    if (story.isOngoing && episode > freeEpisodesAll) {
      return freeAt(story, episode);
    }
    return story.releaseDate(episode);
  }

  /// Story ids that have at least one reader-unlocked episode.
  Set<String> get unlockedStoryIds =>
      _unlocked.map((k) => k.split(':').first).toSet();

  /// Episode numbers the reader unlocked in one series.
  Set<int> unlockedEpisodes(String storyId) {
    final prefix = '$storyId:';
    return _unlocked
        .where((k) => k.startsWith(prefix))
        .map((k) => int.parse(k.substring(prefix.length)))
        .toSet();
  }

  /// Removes all reader unlocks for one series (used by the Library).
  void clearStory(String storyId) {
    _unlocked.removeWhere((k) => k.startsWith('$storyId:'));
    notifyListeners();
  }

  bool isFree(Story story, int episode) {
    if (_unlocked.contains(_key(story.id, episode))) return true;
    if (episode <= freeEpisodesAll) return true;
    if (story.isOngoing) return DateTime.now().isAfter(freeAt(story, episode));
    return episode <= freeEpisodesCompleted;
  }

  bool isLocked(Story story, int episode) => !isFree(story, episode);

  /// True if the reader paid (coins or ad) to unlock this episode.
  bool isUnlockedByReader(Story story, int episode) =>
      _unlocked.contains(_key(story.id, episode));

  /// Days left until an ongoing episode becomes free by waiting.
  int daysUntilFree(Story story, int episode) {
    final left = freeAt(story, episode).difference(DateTime.now());
    return left.isNegative ? 0 : (left.inHours / 24).ceil();
  }

  /// "Free in 5 days" for ongoing episodes still waiting, otherwise null.
  String? freeInLabel(Story story, int episode) {
    if (!story.isOngoing || isFree(story, episode)) return null;
    final days = daysUntilFree(story, episode);
    if (days <= 0) return null;
    return 'Free in $days day${days > 1 ? 's' : ''}';
  }

  int coinPrice(Story story) =>
      story.isOngoing ? ongoingCoinPrice : completedCoinPrice;

  /// Ad unlocks left today for this series. null means unlimited.
  int? adsLeftToday(Story story) {
    if (!story.isOngoing) return null;
    return maxOngoingAdsPerDay - (_adsToday[_dayKey(story.id)] ?? 0);
  }

  /// Ads unlock in order: episode N needs episode N-1 to be free or unlocked.
  bool isPrevEpisodeOpen(Story story, int episode) =>
      episode <= 1 || !isLocked(story, episode - 1);

  /// The next locked episode in order: the only one an ad can unlock.
  bool isNextToUnlock(Story story, int episode) =>
      isLocked(story, episode) && isPrevEpisodeOpen(story, episode);

  bool canUseAd(Story story, int episode) {
    if (!story.adsEnabled) return false;
    if (!isNextToUnlock(story, episode)) return false;
    final left = adsLeftToday(story);
    return left == null || left > 0;
  }

  /// Ongoing series: only the first 3 locked episodes show the ad icon.
  /// Completed series: every locked episode is in the window.
  bool isInAdWindow(Story story, int episode) {
    if (!story.isOngoing) return true;
    var lockedSeen = 0;
    for (var e = 1; e <= story.totalChapters; e++) {
      if (!isLocked(story, e)) continue;
      lockedSeen++;
      if (e == episode) return true;
      if (lockedSeen >= ongoingAdWindow) return false;
    }
    return false;
  }

  /// none: no ad icon. inactive: grey icon. active: purple, can be unlocked now.
  AdState adIconState(Story story, int episode) {
    if (!story.adsEnabled) return AdState.none;
    if (!isLocked(story, episode)) return AdState.none;
    if (!isInAdWindow(story, episode)) return AdState.none;
    return canUseAd(story, episode) ? AdState.active : AdState.inactive;
  }

  /// Returns true if the episode is unlocked.
  bool unlockWithCoins(Story story, int episode) {
    if (!isLocked(story, episode)) return true;
    if (!walletRepository.spendCoins(coinPrice(story))) return false;
    _unlocked.add(_key(story.id, episode));
    notifyListeners();
    return true;
  }

  /// Call only after a rewarded ad finishes.
  bool unlockWithAd(Story story, int episode) {
    if (!canUseAd(story, episode)) return false;
    if (story.isOngoing) {
      final k = _dayKey(story.id);
      _adsToday[k] = (_adsToday[k] ?? 0) + 1;
    }
    _unlocked.add(_key(story.id, episode));
    notifyListeners();
    return true;
  }
}

final unlockRepository = UnlockRepository();
