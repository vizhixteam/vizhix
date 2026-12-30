import 'package:supabase_flutter/supabase_flutter.dart';

class CreatorBadge {
  final bool isVerified;
  final String badgeRole; // none, author, artist, both, official

  const CreatorBadge({required this.isVerified, required this.badgeRole});
}

class CreatorBadgeService {
  static final Map<String, CreatorBadge?> _cache = {};

  Future<CreatorBadge?> badgeFor(String creatorId) async {
    if (_cache.containsKey(creatorId)) return _cache[creatorId];

    final row = await Supabase.instance.client
        .from('creator_badges')
        .select('is_verified, badge_role')
        .eq('creator_id', creatorId)
        .maybeSingle();

    final badge = row == null
        ? null
        : CreatorBadge(
            isVerified: row['is_verified'] as bool,
            badgeRole: row['badge_role'] as String,
          );
    _cache[creatorId] = badge;
    return badge;
  }
}
