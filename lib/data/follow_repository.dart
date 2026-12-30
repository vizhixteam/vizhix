import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'follow_service.dart';

/// Follower counts and follow changes shared across screens.
class FollowRepository extends ChangeNotifier {
  final Map<String, int> _followers = {}; // creator id -> follower count
  int? _myFollowingCount; // how many creators the signed-in reader follows

  /// The cached count if we have one, otherwise the fallback value.
  int followersFor(String creatorId, {required int fallback}) =>
      _followers[creatorId] ?? fallback;

  /// The signed-in reader's following count. Private: only shown on their own profile.
  int get myFollowingCount => _myFollowingCount ?? 0;

  /// Reloads one creator's follower count from the server.
  Future<void> refreshCount(String creatorId) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'creator_followers',
        params: {'p_creator': creatorId},
      );
      _followers[creatorId] = (res as num).toInt();
      notifyListeners();
    } catch (e) {
      debugPrint('Follower count failed: $e');
    }
  }

  /// Reloads how many creators the signed-in reader follows.
  Future<void> refreshMyFollowingCount() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      _myFollowingCount = 0;
      notifyListeners();
      return;
    }
    try {
      final rows = await Supabase.instance.client
          .from('follows')
          .select('creator_id')
          .eq('follower_id', uid)
          .timeout(const Duration(seconds: 10));
      _myFollowingCount = rows.length;
      notifyListeners();
    } catch (e) {
      debugPrint('Following count failed: $e');
    }
  }

  /// Saves a follow or unfollow, then updates both counts from the server.
  Future<void> setFollowing(String creatorId, bool follow) async {
    await FollowService().setFollowing(creatorId, follow);
    await refreshCount(creatorId);
    await refreshMyFollowingCount();
  }
}

final followRepository = FollowRepository();
