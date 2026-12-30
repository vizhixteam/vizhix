import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/story_model.dart';

/// Gift totals come from the server. Gifts are never kept as a balance.
class GiftRepository extends ChangeNotifier {
  final Map<String, int> _totals = {}; // series id -> total gifts

  /// Total gifts a series has received. Uses the server value once loaded.
  int totalFor(Story story) => _totals[story.id] ?? story.totalGifts;

  /// Loads one series' total from the server. Keeps the last known value
  /// if the server can't be reached.
  Future<void> refresh(String seriesId) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'series_gift_total',
        params: {'p_series': seriesId},
      );
      _totals[seriesId] = (res as num).toInt();
      notifyListeners();
    } catch (e) {
      // Offline or server error: the screen keeps the last known total
      debugPrint('Gift total failed: $e');
    }
  }

  /// Sends gifts after the purchase is verified. Returns false on failure,
  /// including when the phone is offline.
  Future<bool> sendGifts(Story story, int gifts) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'send_gifts',
        params: {'p_series': story.id, 'p_gifts': gifts},
      );
      final data = res is String
          ? Map<String, dynamic>.from(jsonDecode(res) as Map)
          : Map<String, dynamic>.from(res as Map);
      _totals[story.id] = (data['series_total'] as num).toInt();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Send gifts failed: $e');
      return false;
    }
  }
}

final giftRepository = GiftRepository();
