import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SubscriptionRepository extends ChangeNotifier {
  // Story ids the signed-in user subscribed to.
  final Set<String> _subscribed = {};

  // Changes still being saved: story id -> true (subscribed) or false (unsubscribed)
  final Map<String, bool> _pending = {};

  bool _listening = false;

  SupabaseClient get _db => Supabase.instance.client;

  Iterable<String> get subscribedIds => _subscribed;

  bool isSubscribed(String storyId) => _subscribed.contains(storyId);

  /// Call once at app start, after Supabase is ready.
  /// Reloads on sign-in and clears on sign-out.
  Future<void> init() async {
    if (!_listening) {
      _listening = true;
      _db.auth.onAuthStateChange.listen((data) {
        if (data.session == null) {
          _subscribed.clear();
          _pending.clear();
          notifyListeners();
        } else {
          refresh();
        }
      });
    }
    await refresh();
  }

  /// Reloads the user's subscriptions from the server.
  /// Keeps any change that is still being saved.
  Future<void> refresh() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await _db
          .from('subscriptions')
          .select('series_id')
          .eq('user_id', user.id)
          .timeout(const Duration(seconds: 10));

      _subscribed
        ..clear()
        ..addAll(rows.map((r) => r['series_id'] as String));

      // Put back the changes that are still saving
      _pending.forEach((id, on) {
        if (on) {
          _subscribed.add(id);
        } else {
          _subscribed.remove(id);
        }
      });
      notifyListeners();
    } catch (e) {
      debugPrint('SUB refresh failed: $e');
    }
  }

  /// Returns true if now subscribed, false if now unsubscribed.
  /// Updates at once, then saves. Rolls back if the save fails.
  bool toggle(String storyId) {
    final user = _db.auth.currentUser;
    final nowOn = !_subscribed.contains(storyId);
    debugPrint('SUB toggle $storyId nowOn=$nowOn user=${user?.id}');

    if (user == null) {
      // Not signed in: nothing can be saved, so change nothing
      return _subscribed.contains(storyId);
    }

    if (nowOn) {
      _subscribed.add(storyId);
    } else {
      _subscribed.remove(storyId);
    }
    _pending[storyId] = nowOn;
    notifyListeners();

    _save(user.id, storyId, nowOn);
    return nowOn;
  }

  Future<void> _save(String userId, String storyId, bool on) async {
    try {
      if (on) {
        await _db.from('subscriptions').upsert({
          'user_id': userId,
          'series_id': storyId,
        }, ignoreDuplicates: true);
      } else {
        await _db
            .from('subscriptions')
            .delete()
            .eq('user_id', userId)
            .eq('series_id', storyId);
      }
      debugPrint('SUB saved $storyId on=$on');
    } catch (e) {
      debugPrint('SUB save failed $storyId on=$on: $e');
      // Undo only if this is still the latest change for this series
      if (_pending[storyId] == on) {
        if (on) {
          _subscribed.remove(storyId);
        } else {
          _subscribed.add(storyId);
        }
        notifyListeners();
      }
    } finally {
      if (_pending[storyId] == on) _pending.remove(storyId);
    }
  }
}

final subscriptionRepository = SubscriptionRepository();
