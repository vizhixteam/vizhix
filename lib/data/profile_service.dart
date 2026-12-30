import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class MyProfile {
  final String email;
  final String? username;
  final String? displayName;
  final String? avatarUrl;
  final String? googleAvatarUrl;

  const MyProfile({
    required this.email,
    this.username,
    this.displayName,
    this.avatarUrl,
    this.googleAvatarUrl,
  });
}

class ProfileService {
  SupabaseClient get _db => Supabase.instance.client;

  static final _usernameRule = RegExp(r'^[a-z0-9_]{3,20}$');
  static bool isValidUsername(String value) => _usernameRule.hasMatch(value);

  Future<MyProfile?> loadMine() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final row = await _db
        .from('profiles')
        .select('username, display_name, avatar_url')
        .eq('id', user.id)
        .maybeSingle();

    final meta = user.userMetadata ?? {};
    final googleAvatar = meta['avatar_url'] as String?;

    return MyProfile(
      email: user.email ?? '',
      username: row?['username'] as String?,
      displayName:
          (row?['display_name'] as String?) ??
          (meta['full_name'] as String?) ??
          (meta['name'] as String?),
      avatarUrl: (row?['avatar_url'] as String?) ?? googleAvatar,
      googleAvatarUrl: googleAvatar,
    );
  }

  /// Uploads a photo to the avatars bucket and returns its public URL.
  Future<String> uploadAvatar(Uint8List bytes) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please sign in first.');

    final path = '${user.id}/avatar.jpg';
    final storage = _db.storage.from('avatars');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(upsert: true),
    );
    final url = storage.getPublicUrl(path);
    // Adds a changing number so the app doesn't show an old cached photo.
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<bool> isUsernameAvailable(String username) async {
    final result = await _db.rpc(
      'is_username_available',
      params: {'candidate': username},
    );
    return result as bool;
  }

  Future<void> save({
    required String username,
    required String displayName,
    String? avatarUrl,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please sign in first.');

    try {
      await _db
          .from('profiles')
          .update({
            'username': username,
            'display_name': displayName,
            'avatar_url': avatarUrl,
          })
          .eq('id', user.id);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw Exception('That username is taken. Try another.');
      }
      rethrow;
    }
  }
}
