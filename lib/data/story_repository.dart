import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/episode.dart';
import '../models/story_model.dart';

/// The only place the app gets its series.
/// Loaded from Supabase at startup and on pull-to-refresh.
final storyRepository = StoryRepository();

class StoryRepository extends ChangeNotifier {
  List<Story> _stories = const [];

  List<Story> all() => _stories;

  Story? byId(String id) {
    for (final s in _stories) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> load() async {
    final db = Supabase.instance.client;

    final seriesList = List<Map<String, dynamic>>.from(
      await db
          .from('series')
          .select(
            'id, title, synopsis, is_comic, status, cover_path, creator_id, created_at, genres, subgenres, updated_at',
          )
          .order('created_at', ascending: false),
    );

    if (seriesList.isEmpty) {
      _stories = const [];
      notifyListeners();
      return;
    }

    final ids = [for (final r in seriesList) r['id'] as String];
    final creatorIds = {
      for (final r in seriesList)
        if (r['creator_id'] != null) r['creator_id'] as String,
    }.toList();

    final profiles = List<Map<String, dynamic>>.from(
      await db
          .from('public_profiles')
          .select('creator_id, username, display_name')
          .inFilter('creator_id', creatorIds),
    );

    final langRows = List<Map<String, dynamic>>.from(
      await db
          .from('series_languages')
          .select('series_id, language, title, synopsis')
          .inFilter('series_id', ids),
    );

    final episodeRows = List<Map<String, dynamic>>.from(
      await db
          .from('episodes')
          .select(
            'series_id, language, number, title, synopsis, created_at, thumbnail_path',
          )
          .inFilter('series_id', ids)
          .order('number'),
    );

    // Reads, likes and trend score. If this fails, stories still load with zeros.
    var rankRows = <Map<String, dynamic>>[];
    try {
      final raw = await db.rpc('series_ranking');
      rankRows = List<Map<String, dynamic>>.from(raw as List);
    } catch (e) {
      debugPrint('Ranking load failed: $e');
    }
    final rankById = <String, Map<String, dynamic>>{
      for (final r in rankRows) r['series_id'] as String: r,
    };

    final names = <String, String>{
      for (final p in profiles)
        p['creator_id'] as String:
            (p['display_name'] as String?) ??
            (p['username'] as String?) ??
            'Unknown creator',
    };

    // seriesId -> languages, and per-language titles and synopses.
    // Empty values are skipped, so the primary title and synopsis are used instead.
    final languages = <String, List<String>>{};
    final titlesById = <String, Map<String, String>>{};
    final synopsesById = <String, Map<String, String>>{};
    for (final r in langRows) {
      final seriesId = r['series_id'] as String;
      final language = r['language'] as String;
      languages.putIfAbsent(seriesId, () => []).add(language);

      final title = _clean(r['title']);
      if (title != null) {
        titlesById.putIfAbsent(seriesId, () => {})[language] = title;
      }

      final synopsis = _clean(r['synopsis']);
      if (synopsis != null) {
        synopsesById.putIfAbsent(seriesId, () => {})[language] = synopsis;
      }
    }

    // Episodes have no publish date column yet, so they use the series creation date.
    final createdAtById = <String, DateTime>{
      for (final s in seriesList)
        s['id'] as String:
            DateTime.tryParse((s['created_at'] as String?) ?? '') ??
            DateTime(2026, 1, 1),
    };

    final isComicById = <String, bool>{
      for (final s in seriesList)
        s['id'] as String: (s['is_comic'] as bool?) ?? false,
    };

    // seriesId -> language -> episodes
    final episodes = <String, Map<String, List<Episode>>>{};
    for (final r in episodeRows) {
      final seriesId = r['series_id'] as String;
      final language = r['language'] as String;
      final number = (r['number'] as num).toInt();
      final unit = (isComicById[seriesId] ?? false) ? 'Episode' : 'Chapter';
      episodes
          .putIfAbsent(seriesId, () => {})
          .putIfAbsent(language, () => [])
          .add(
            Episode(
              seriesId: seriesId,
              language: language,
              number: number,
              title: _clean(r['title']) ?? '$unit $number',
              synopsis: _clean(r['synopsis']),
              thumbnailPath: _clean(r['thumbnail_path']),
              publishedAt:
                  DateTime.tryParse((r['created_at'] as String?) ?? '') ??
                  createdAtById[seriesId]!,
            ),
          );
    }

    for (final byLanguage in episodes.values) {
      for (final list in byLanguage.values) {
        list.sort((a, b) => a.number.compareTo(b.number));
      }
    }

    _stories = [
      for (final s in seriesList)
        _toStory(
          s,
          names,
          languages[s['id']] ?? const ['English'],
          episodes[s['id']] ?? const {},
          rankById[s['id']],
          titlesById[s['id']] ?? const {},
          synopsesById[s['id']] ?? const {},
        ),
    ];
    notifyListeners();
  }

  /// Trims text from the database. Returns null when it is empty.
  String? _clean(Object? value) {
    final text = (value as String?)?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  Story _toStory(
    Map<String, dynamic> s,
    Map<String, String> names,
    List<String> langs,
    Map<String, List<Episode>> eps,
    Map<String, dynamic>? rank,
    Map<String, String> titles,
    Map<String, String> synopses,
  ) {
    return Story(
      id: s['id'] as String,
      title: s['title'] as String,
      genre: List<String>.from((s['genres'] as List?) ?? const []),
      subgenre: List<String>.from((s['subgenres'] as List?) ?? const []),
      coverPath: (s['cover_path'] as String?) ?? '',
      creator: names[s['creator_id'] ?? ''] ?? 'Unknown creator',
      creatorId: s['creator_id'] as String?,
      synopsis: (s['synopsis'] as String?) ?? '',
      secondaryTitles: titles,
      secondarySynopses: synopses,
      isComic: (s['is_comic'] as bool?) ?? false,
      createdAt: DateTime.tryParse((s['created_at'] as String?) ?? ''),
      updatedAt: DateTime.tryParse((s['updated_at'] as String?) ?? ''),
      isOngoing: s['status'] == 'ongoing',
      totalReads: (rank?['reads_total'] as num?)?.toInt() ?? 0,
      weeklyReads: (rank?['reads_7d'] as num?)?.toInt() ?? 0,
      weeklySearches: 0, // search counts are not tracked yet
      totalGifts: 0,
      likes: (rank?['likes_total'] as num?)?.toInt() ?? 0,
      trendScore: (rank?['trend_score'] as num?)?.toInt() ?? 0,
      episodesByLanguage: {
        for (final lang in langs) lang: eps[lang] ?? const <Episode>[],
      },
    );
  }
}

/// Same type only; series sharing the most genres first, then total reads.
List<Story> similarStories(Story story, {int limit = 15}) {
  int score(Story s) => s.genre.where(story.genre.contains).length;

  final pool = storyRepository.all().where((s) => s.isComic == story.isComic);

  final others = pool.where((s) => s.id != story.id).toList()
    ..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      return byScore != 0 ? byScore : b.totalReads.compareTo(a.totalReads);
    });

  return others.take(limit).toList();
}
