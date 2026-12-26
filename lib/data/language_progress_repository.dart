import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/story_model.dart';

const String _progressKey = 'language_progress_v1';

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

  Map<String, dynamic> toJson() => {
    'last': lastChapter,
    'done': finishedChapters,
    'at': lastReadAt?.millisecondsSinceEpoch,
    'pct': lastPercent,
  };

  factory LanguageProgress.fromJson(Map<String, dynamic> json) =>
      LanguageProgress(
        lastChapter: json['last'] as int? ?? 0,
        finishedChapters: json['done'] as int? ?? 0,
        lastReadAt: json['at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
        lastPercent: (json['pct'] as num?)?.toDouble() ?? 0,
      );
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

/// Tracks progress per series and per language.
/// A language is started once any chapter in it is opened.
class LanguageProgressRepository extends ChangeNotifier {
  // storyId -> language -> progress
  final Map<String, Map<String, LanguageProgress>> _data = {};

  /// Call once at app start.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw == null) return;

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    decoded.forEach((storyId, langs) {
      final map = <String, LanguageProgress>{};
      (langs as Map<String, dynamic>).forEach((lang, value) {
        map[lang] = LanguageProgress.fromJson(value as Map<String, dynamic>);
      });
      _data[storyId] = map;
    });
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final encodable = _data.map(
      (storyId, langs) =>
          MapEntry(storyId, langs.map((lang, p) => MapEntry(lang, p.toJson()))),
    );
    await prefs.setString(_progressKey, jsonEncode(encodable));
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
    _save();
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
    _save();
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
    _save();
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
  /// Completed: the reader has finished at least one language of this series.
  bool isCompleted(Story story) {
    return startedLanguages(story.id)
        .any((lang) => isLanguageFinished(story, lang));
  }
}

final languageProgressRepository = LanguageProgressRepository();
