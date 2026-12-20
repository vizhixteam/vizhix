import 'dart:async';

import 'package:flutter/material.dart';

class ImpressionBatcher {
  final Map<String, int> _counts = {}; // "seriesId:episode" -> impressions
  Timer? _timer;

  void add(String seriesId, int episode) {
    final key = '$seriesId:$episode';
    _counts[key] = (_counts[key] ?? 0) + 1;
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) => flush());
  }

  /// Call when the reader closes or the app goes to the background.
  Future<void> flush() async {
    if (_counts.isEmpty) return;
    final batch = Map<String, int>.from(_counts);
    _counts.clear();

    // Later: save to SQLite first, then send to the server.
    // Saving first means a killed app doesn't lose the count.
    debugPrint('Banner impressions: $batch');
  }
}
