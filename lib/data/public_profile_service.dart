import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_text_styles.dart';
import '../utils/snack.dart';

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

    /// Links the creator added to their profile, in the order they set.
  Future<List<CreatorLink>> loadLinks(String creatorId) async {
    final rows = await _db
        .from('creator_links')
        .select('label, url')
        .eq('creator_id', creatorId)
        .order('position');

    return [
      for (final r in rows)
        CreatorLink(label: r['label'] as String, url: r['url'] as String),
    ];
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
class CreatorLink {
  final String label;
  final String url;

  const CreatorLink({required this.label, required this.url});
}