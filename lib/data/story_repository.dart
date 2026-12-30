import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/episode.dart';
import '../models/story_model.dart';

/// The only place the app gets its series.
/// Loaded once at startup from Supabase. The database returns only approved
/// series, so pending ones stay hidden.
final storyRepository = StoryRepository();

class StoryRepository {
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
            'id, title, synopsis, is_comic, status, cover_path, creator_id, created_at',
          )
          .order('created_at', ascending: false),
    );

    if (seriesList.isEmpty) {
      _stories = const [];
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
          .select('series_id, language')
          .inFilter('series_id', ids),
    );

    final episodeRows = List<Map<String, dynamic>>.from(
      await db
          .from('episodes')
          .select('series_id, language, number, title')
          .inFilter('series_id', ids)
          .order('number'),
    );

    final names = <String, String>{
      for (final p in profiles)
        p['creator_id'] as String:
            (p['display_name'] as String?) ??
            (p['username'] as String?) ??
            'Unknown creator',
    };

    final languages = <String, List<String>>{};
    for (final r in langRows) {
      languages
          .putIfAbsent(r['series_id'] as String, () => [])
          .add(r['language'] as String);
    }

    // Episodes have no publish date column yet, so they use the series creation date.
    final createdAtById = <String, DateTime>{
      for (final s in seriesList)
        s['id'] as String:
            DateTime.tryParse((s['created_at'] as String?) ?? '') ??
            DateTime(2026, 1, 1),
    };

    // seriesId -> language -> episodes
    final episodes = <String, Map<String, List<Episode>>>{};
    for (final r in episodeRows) {
      final seriesId = r['series_id'] as String;
      final language = r['language'] as String;
      final number = r['number'] as int;
      episodes
          .putIfAbsent(seriesId, () => {})
          .putIfAbsent(language, () => [])
          .add(
            Episode(
              seriesId: seriesId,
              language: language,
              number: number,
              title: (r['title'] as String?) ?? 'Episode $number',
              publishedAt: createdAtById[seriesId]!,
            ),
          );
    }

    _stories = [
      for (final s in seriesList)
        _toStory(
          s,
          names,
          languages[s['id']] ?? const ['English'],
          episodes[s['id']] ?? const {},
        ),
    ];
  }

  Story _toStory(
    Map<String, dynamic> s,
    Map<String, String> names,
    List<String> langs,
    Map<String, List<Episode>> eps,
  ) {
    return Story(
      id: s['id'] as String,
      title: s['title'] as String,
      genre: const [],
      subgenre: const [],
      coverPath: (s['cover_path'] as String?) ?? '',
      creator: names[s['creator_id'] ?? ''] ?? 'Unknown creator',
      creatorId: s['creator_id'] as String?,
      synopsis: (s['synopsis'] as String?) ?? '',
      isComic: (s['is_comic'] as bool?) ?? false,
      createdAt: DateTime.tryParse((s['created_at'] as String?) ?? ''),
      isOngoing: s['status'] == 'ongoing',
      totalReads: 0,
      weeklyReads: 0,
      weeklySearches: 0,
      totalGifts: 0,
      likes: 0,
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
