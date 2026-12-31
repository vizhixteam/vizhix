import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/story_model.dart';

/// Progress in one language of one series.
class LanguageProgress {
  int lastChapter; // furthest chapter the reader has opened
  int finishedChapters; // chapters finished, counted from chapter 1
  DateTime? lastReadAt; // when this language was last opened
  double lastPercent; // where inside lastChapter the reader stopped, 0 to 1

  LanguageProgress({
    this.lastChapter = 0,
    this.finishedChapters = 0,
    this.lastReadAt,
    this.lastPercent = 0,
  });
}

/// Where the reader should continue: the unfinished language and chapter.
class ReadingSpot {
  final String language;
  final int chapter;
  final int total;
  final double progress; // 0 to 1, within this language
  final double percent; // where inside the chapter to resume, 0 to 1

  const ReadingSpot({
    required this.language,
    required this.chapter,
    required this.total,
    required this.progress,
    required this.percent,
  });
}

/// Tracks progress per series and per language, saved on the server.
/// Changes are sent a few seconds after the last one, or when the app
/// goes to the background.
class LanguageProgressRepository extends ChangeNotifier {
  // storyId -> language -> progress
  final Map<String, Map<String, LanguageProgress>> _data = {};

  // Changes not saved yet: "storyId|language"
  final Set<String> _dirty = {};
  Timer? _timer;
  bool _watching = false;

  SupabaseClient get _db => Supabase.instance.client;

  /// Call once at app start, after Supabase is ready.
  /// Reloads on sign-in and clears on sign-out.
  Future<void> init() async {
    if (!_watching) {
      _watching = true;
      _db.auth.onAuthStateChange.listen((data) {
        if (data.session == null) {
          _data.clear();
          _dirty.clear();
          notifyListeners();
        } else {
          load();
        }
      });
    }
    await load();
  }

  /// Loads the user's progress from the server.
  /// Keeps any change that hasn't been saved yet.
  Future<void> load() async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await _db
          .from('reading_progress')
          .select()
          .eq('user_id', user.id)
          .timeout(const Duration(seconds: 10));

      for (final r in rows) {
        final storyId = r['series_id'] as String;
        final lang = r['language'] as String;
        if (_dirty.contains('$storyId|$lang')) continue;

        _data.putIfAbsent(storyId, () => {})[lang] = LanguageProgress(
          lastChapter: (r['last_chapter'] as num).toInt(),
          finishedChapters: (r['finished_chapters'] as num).toInt(),
          lastReadAt: DateTime.parse(r['last_read_at'] as String).toLocal(),
          lastPercent: (r['last_percent'] as num).toDouble(),
        );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Progress load failed: $e');
    }
  }

  /// Sends every unsaved change now. Called by the timer and when the app
  /// goes to the background. If the save fails, it is tried again next time.
  Future<void> flush() async {
    _timer?.cancel();
    final user = _db.auth.currentUser;
    if (user == null || _dirty.isEmpty) return;

    final keys = _dirty.toList();
    _dirty.clear();

    final rows = <Map<String, dynamic>>[];
    for (final key in keys) {
      final parts = key.split('|');
      final p = _data[parts[0]]?[parts[1]];
      if (p == null) continue;
      rows.add({
        'user_id': user.id,
        'series_id': parts[0],
        'language': parts[1],
        'last_chapter': p.lastChapter,
        'last_percent': p.lastPercent,
        'finished_chapters': p.finishedChapters,
        'last_read_at': (p.lastReadAt ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
      });
    }
    if (rows.isEmpty) return;

    try {
      await _db
          .from('reading_progress')
          .upsert(rows, onConflict: 'user_id,series_id,language');
    } catch (e) {
      debugPrint('Progress save failed: $e');
      _dirty.addAll(keys);
    }
  }

  /// Marks one language as changed and schedules a save in a few seconds.
  void _markDirty(String storyId, String language) {
    _dirty.add('$storyId|$language');
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), flush);
  }

  LanguageProgress? progressFor(String storyId, String language) =>
      _data[storyId]?[language];

  LanguageProgress _ensure(String storyId, String language) => _data
      .putIfAbsent(storyId, () => {})
      .putIfAbsent(language, () => LanguageProgress());

  /// Notifies listeners after the current build finishes. Needed because
  /// the reader records progress from initState, during a build.
  void _notify() => scheduleMicrotask(notifyListeners);

  /// The reader opened a chapter, so this language is now started.
  void recordOpen(Story story, String language, int chapter) {
    final p = _ensure(story.id, language);
    if (chapter > p.lastChapter) {
      p.lastChapter = chapter;
      p.lastPercent = 0;
    }
    p.lastReadAt = DateTime.now();
    _notify();
    _markDirty(story.id, language);
  }

  /// Saves where the reader stopped. Called when the reader closes or the
  /// app goes to the background. Earlier chapters never move the place back.
  void savePosition(Story story, String language, int chapter, double percent) {
    final p = _ensure(story.id, language);
    if (chapter > p.lastChapter) {
      p.lastChapter = chapter;
      p.lastPercent = percent;
    } else if (chapter == p.lastChapter) {
      p.lastPercent = percent;
    }
    _markDirty(story.id, language);
  }

  /// The reader finished a chapter. Finishing the last chapter of a language
  /// counts the whole language as finished.
  void recordFinished(Story story, String language, int chapter) {
    final p = _ensure(story.id, language);
    final total = story.chaptersFor(language);

    if (chapter > p.lastChapter) p.lastChapter = chapter;
    if (chapter >= total) {
      p.finishedChapters = total;
    } else if (chapter > p.finishedChapters) {
      p.finishedChapters = chapter;
    }

    p.lastReadAt = DateTime.now();
    _notify();
    _markDirty(story.id, language);
  }

  /// Where to resume a chapter in this language. 0 means from the top.
  /// Positions at 98% or more count as finished, so they restart.
  double percentFor(String storyId, String language, int chapter) {
    final p = progressFor(storyId, language);
    if (p == null || p.lastChapter != chapter) return 0;
    return p.lastPercent >= 0.98 ? 0 : p.lastPercent;
  }

  /// The most recent time any language of this series was opened.
  DateTime? lastReadAt(String storyId) {
    final langs = _data[storyId];
    if (langs == null || langs.isEmpty) return null;

    DateTime? latest;
    for (final p in langs.values) {
      final t = p.lastReadAt;
      if (t != null && (latest == null || t.isAfter(latest))) latest = t;
    }
    return latest;
  }

  /// Languages the reader has opened for this series.
  List<String> startedLanguages(String storyId) =>
      _data[storyId]?.keys.toList() ?? const [];

  bool isLanguageFinished(Story story, String language) {
    final total = story.chaptersFor(language);
    final p = progressFor(story.id, language);
    return p != null && total > 0 && p.finishedChapters >= total;
  }

  /// The unfinished language the reader opened most recently, or null.
  String? unfinishedLanguage(Story story) {
    String? best;
    DateTime? bestAt;
    for (final lang in startedLanguages(story.id)) {
      if (isLanguageFinished(story, lang)) continue;
      final at = progressFor(story.id, lang)?.lastReadAt;
      final isNewer = bestAt == null || (at != null && at.isAfter(bestAt));
      if (best == null || (at != null && isNewer)) {
        best = lang;
        bestAt = at;
      }
    }
    return best;
  }

  /// The unfinished language, the chapter to continue from, and where in it.
  ReadingSpot? readingSpot(Story story) {
    final lang = unfinishedLanguage(story);
    if (lang == null) return null;

    final p = progressFor(story.id, lang);
    final total = story.chaptersFor(lang);
    final chapter = (p?.lastChapter ?? 0) == 0 ? 1 : p!.lastChapter;
    final done = p?.finishedChapters ?? 0;

    return ReadingSpot(
      language: lang,
      chapter: chapter,
      total: total,
      progress: total == 0 ? 0 : (done / total).clamp(0.0, 1.0),
      percent: percentFor(story.id, lang, chapter),
    );
  }

  /// Reading: at least one started language is still unfinished.
  bool isReading(Story story) => unfinishedLanguage(story) != null;

  /// Completed: the reader has finished at least one language of this series.
  bool isCompleted(Story story) {
    return startedLanguages(story.id)
        .any((lang) => isLanguageFinished(story, lang));
  }
}

final languageProgressRepository = LanguageProgressRepository();
