import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/story_model.dart';
import 'wallet_repository.dart';

const int unlockCoinPrice = 10; // every locked episode: 10 coins or 1 ad
const int endedFreeEpisodes = 5; // ended series: episodes 1 to 5 always free

enum AdState { none, active }

/// Unlocks are per language: "storyId|language|episode".
/// The server decides every unlock (unlock_episode in the database).
/// The rules below only decide what the screens show.
class UnlockRepository extends ChangeNotifier {
  final Set<String> _unlocked = {};

  /// Message from the last failed unlock, e.g. "Not enough coins".
  String? lastError;

  String _key(String storyId, String language, int episode) =>
      '$storyId|$language|$episode';

  // ---------- Server ----------

  /// Loads this reader's unlocks. Call at startup and after sign-in.
  /// If the phone is offline, keeps the unlocks already loaded.
  Future<void> loadFromServer() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    try {
      final rows = await Supabase.instance.client
          .from('episode_unlocks')
          .select('series_id, language, episode_number')
          .eq('user_id', uid);

      _unlocked
        ..clear()
        ..addAll([
          for (final r in rows)
            _key(
              r['series_id'] as String,
              r['language'] as String,
              r['episode_number'] as int,
            ),
        ]);
      notifyListeners();
    } catch (e) {
      debugPrint('Unlocks load failed: $e');
    }
  }

  Future<bool> _unlockOnServer(
    Story story,
    String language,
    int episode,
    String method,
  ) async {
    if (!isLocked(story, language, episode)) return true;

    lastError = null;
    try {
      final res = await Supabase.instance.client.rpc(
        'unlock_episode',
        params: {
          'p_series': story.id,
          'p_language': language,
          'p_episode': episode,
          'p_method': method,
        },
      );
      final data = res is String
          ? Map<String, dynamic>.from(jsonDecode(res) as Map)
          : Map<String, dynamic>.from(res as Map);

      if (data['coins_left'] != null) {
        walletRepository.setCoins((data['coins_left'] as num).toInt());
      }
      _unlocked.add(_key(story.id, language, episode));
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      lastError = e.message;
      debugPrint('Unlock failed: ${e.message}');
      return false;
    } catch (e) {
      lastError = 'Could not unlock. Check your internet and try again.';
      debugPrint('Unlock failed: $e');
      return false;
    }
  }

  // ---------- Free rules (for display) ----------

  /// Ended series: how many of the last episodes are locked, by total length.
  /// 1-5: none. 6-10: last 1. 11-15: last 2. 16+: last 3.
  static int endedLockedCount(int total) {
    if (total <= endedFreeEpisodes) return 0;
    if (total <= 10) return 1;
    if (total <= 15) return 2;
    return 3;
  }

  bool isFree(Story story, String language, int episode) {
    if (_unlocked.contains(_key(story.id, language, episode))) return true;

    final total = story.chaptersFor(language);
    if (story.isOngoing) {
      // Every episode is free except the latest, which stays locked
      // until the next episode is published.
      return episode < total;
    }
    return episode <= total - endedLockedCount(total);
  }

  bool isLocked(Story story, String language, int episode) =>
      !isFree(story, language, episode);

  /// True if the reader paid (coins or ad) to unlock this episode in this language.
  bool isUnlockedByReader(Story story, String language, int episode) =>
      _unlocked.contains(_key(story.id, language, episode));

  /// "Free when the next episode is out" for the locked latest episode
  /// of an ongoing series. Otherwise null.
  String? freeInLabel(Story story, String language, int episode) {
    if (!story.isOngoing || isFree(story, language, episode)) return null;
    return 'Free when the next episode is out';
  }

  // ---------- Prices and ads (for display) ----------

  int coinPrice(Story story) => unlockCoinPrice;

  /// One rewarded ad unlocks one locked episode. No daily cap, no order.
  AdState adIconState(Story story, String language, int episode) {
    if (!story.adsEnabled) return AdState.none;
    if (!isLocked(story, language, episode)) return AdState.none;
    return AdState.active;
  }

  // ---------- Unlocking (server decides) ----------

  /// Coins work in any order. The server checks the balance.
  Future<bool> unlockWithCoins(Story story, String language, int episode) =>
      _unlockOnServer(story, language, episode, 'coins');

  /// Call only after a rewarded ad finishes. The server checks the rules.
  Future<bool> unlockWithAd(Story story, String language, int episode) =>
      _unlockOnServer(story, language, episode, 'ad');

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
