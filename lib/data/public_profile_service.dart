import 'package:supabase_flutter/supabase_flutter.dart';

class PublicProfile {
  final String creatorId;
  final String? username;
  final String? displayName;
  final String? avatarUrl;
  final String? bio;
  final bool isVerified;
  final String badgeRole;
  final int followers;

  const PublicProfile({
    required this.creatorId,
    this.username,
    this.displayName,
    this.avatarUrl,
    this.bio,
    required this.isVerified,
    required this.badgeRole,
    this.followers = 0,
  });
}

class PublicSeries {
  final String id;
  final String title;
  final String coverPath;
  final bool isComic;

  const PublicSeries({
    required this.id,
    required this.title,
    required this.coverPath,
    required this.isComic,
  });
}

class PublicProfileService {
  SupabaseClient get _db => Supabase.instance.client;

  Future<PublicProfile?> loadProfile(String creatorId) async {
    final row = await _db
        .from('public_profiles')
        .select()
        .eq('creator_id', creatorId)
        .maybeSingle();
    if (row == null) return null;

    return PublicProfile(
      creatorId: row['creator_id'] as String,
      username: row['username'] as String?,
      displayName: row['display_name'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      bio: row['bio'] as String?,
      isVerified: row['is_verified'] as bool? ?? false,
      badgeRole: row['badge_role'] as String? ?? 'none',
      followers: (row['followers'] as num?)?.toInt() ?? 0,
    );
  }

  /// Only approved series are returned, because of the series policy.
  Future<List<PublicSeries>> loadSeries(String creatorId) async {
    final rows = await _db
        .from('series')
        .select('id, title, cover_path, is_comic')
        .eq('creator_id', creatorId)
        .eq('review_status', 'approved')
        .order('created_at', ascending: false);

    return [
      for (final r in rows)
        PublicSeries(
          id: r['id'] as String,
          title: r['title'] as String,
          coverPath: r['cover_path'] as String? ?? '',
          isComic: r['is_comic'] as bool? ?? false,
        ),
    ];
  }
}
