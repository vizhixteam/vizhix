import 'episode.dart';

class Story {
  final String id;
  final String title;
  final List<String> genre;
  final List<String> subgenre;
  final String coverPath;
  final String creator;
  final String synopsis;
  final bool isComic;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isOngoing; // true = still releasing (early access)
  final bool adsEnabled; // creator allows watch-an-ad unlocks
  final int totalReads;
  final int weeklyReads;
  final int weeklySearches; // how often readers searched for it this week
  final int totalGifts;
  final int likes;
  final String?
  creatorId; // profiles.id of the creator, null for unlinked stories
  /// Trend score: 7-day reads + 2 x 7-day shares + 7-day likes. From series_ranking.
  final int trendScore;

  /// Episodes for each language this series was uploaded in.
  /// Filled from Supabase by StoryRepository.
  final Map<String, List<Episode>> episodesByLanguage;

  /// Creator's titles in other languages, e.g. {'Tamil': 'சிவா'}.
  final Map<String, String> secondaryTitles;

  /// Creator's synopses in other languages, e.g. {'Tamil': '...'}.
  final Map<String, String> secondarySynopses;

  const Story({
    required this.id,
    required this.title,
    required this.genre,
    required this.subgenre,
    required this.coverPath,
    required this.creator,
    required this.synopsis,
    required this.totalReads,
    required this.weeklyReads,
    required this.weeklySearches,
    required this.totalGifts,
    required this.likes,
    required this.episodesByLanguage,
    this.isComic = false,
    required this.createdAt,
    required this.updatedAt,
    this.isOngoing = false,
    this.adsEnabled = true,
    this.secondaryTitles = const {},
    this.secondarySynopses = const {},
    required this.creatorId,
    this.trendScore = 0,
  });

  /// Languages this series was uploaded in.
  List<String> get languages => episodesByLanguage.keys.toList();

  String get defaultLanguage => languages.isEmpty ? 'English' : languages.first;

  bool get hasMultipleLanguages => languages.length > 1;

  /// Up to two language names, then "+ n" for the rest: "English, Tamil +2".
  String languageLine() {
    if (!hasMultipleLanguages) return '';
    final names = languages.take(2).join(', ');
    final rest = languages.length - 2;
    return rest > 0 ? '$names +$rest' : names;
  }

  List<Episode> episodesFor(String language) =>
      episodesByLanguage[language] ?? const [];

  int chaptersFor(String language) => episodesFor(language).length;

  /// Chapter count for the default language.
  int get totalChapters => chaptersFor(defaultLanguage);

  /// The episode with this number in this language, or null.
  Episode? episodeAt(String language, int number) {
    for (final episode in episodesFor(language)) {
      if (episode.number == number) return episode;
    }
    return null;
  }

  /// The title to show for a language: its secondary title if the creator
  /// gave one, otherwise the primary title.
  String titleFor(String language) => secondaryTitles[language] ?? title;

  /// The synopsis to show for a language, falling back to the primary one.
  String synopsisFor(String language) =>
      secondarySynopses[language] ?? synopsis;

  /// When an episode was published. Falls back to the series creation date.
  DateTime releaseDate(int chapter, {String? language}) =>
      episodeAt(language ?? defaultLanguage, chapter)?.publishedAt ??
      (createdAt ?? DateTime(2026, 1, 1));

  /// Comics are image chapters. Novels are always text.
  bool isImageChapter(int chapter) => isComic;

  String get primaryGenre => genre.isEmpty ? '' : genre.first;

  String get creatorName => creator;

  String get summary => synopsis;

  /// The creator has finished the series (no more episodes coming).
  bool get isCompleted => !isOngoing;
}
