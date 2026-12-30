import 'package:supabase_flutter/supabase_flutter.dart';

class FollowService {
  SupabaseClient get _db => Supabase.instance.client;

  Future<bool> isFollowing(String creatorId) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return false;

    final row = await _db
        .from('follows')
        .select('creator_id')
        .eq('follower_id', uid)
        .eq('creator_id', creatorId)
        .maybeSingle();
    return row != null;
  }

  Future<void> setFollowing(String creatorId, bool follow) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw Exception('Please sign in first.');

    if (follow) {
      await _db.from('follows').upsert({
        'follower_id': uid,
        'creator_id': creatorId,
      }, ignoreDuplicates: true);
    } else {
      await _db
          .from('follows')
          .delete()
          .eq('follower_id', uid)
          .eq('creator_id', creatorId);
    }
  }
}
