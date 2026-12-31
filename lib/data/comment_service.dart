import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and writes comments, likes and reports through the database functions.
class CommentService {
  SupabaseClient get _db => Supabase.instance.client;

  /// One flat list for the chapter. Replies carry parent_id.
  Future<List<Map<String, dynamic>>> list(
    String seriesId,
    String language,
    int chapter,
  ) async {
    final res = await _db.rpc(
      'list_comments',
      params: {
        'p_series': seriesId,
        'p_language': language,
        'p_chapter': chapter,
      },
    );
    final rows = (res as List?) ?? const [];
    return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
  }

  Future<void> post({
    required String seriesId,
    required String language,
    required int chapter,
    required String body,
    int? percent,
    required bool isSpoiler,
    String? parentId,
    String? replyToName,
  }) async {
    await _db.rpc(
      'post_comment',
      params: {
        'p_series': seriesId,
        'p_language': language,
        'p_chapter': chapter,
        'p_body': body,
        'p_percent': percent,
        'p_spoiler': isSpoiler,
        'p_parent': parentId,
        'p_reply_to_name': replyToName,
      },
    );
  }

  Future<void> delete(String commentId) async {
    await _db.rpc('delete_comment', params: {'p_id': commentId});
  }

  Future<({bool liked, int likes})> toggleLike(String commentId) async {
    final res = await _db.rpc(
      'toggle_comment_like',
      params: {'p_id': commentId},
    );
    final data = res is String
        ? Map<String, dynamic>.from(jsonDecode(res) as Map)
        : Map<String, dynamic>.from(res as Map);
    return (
      liked: data['liked'] as bool,
      likes: (data['likes'] as num).toInt(),
    );
  }

  Future<void> report(
    String commentId,
    String reason, {
    String? details,
  }) async {
    await Supabase.instance.client.rpc(
      'report_comment',
      params: {'p_id': commentId, 'p_reason': reason, 'p_details': details},
    );
  }
}

final commentService = CommentService();
