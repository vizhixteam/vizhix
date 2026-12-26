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
  final bool isOngoing; // true = still releasing (early access)
  final bool adsEnabled; // creator allows watch-an-ad unlocks
  final int totalReads;
  final int weeklyReads;
  final int weeklySearches; // how often readers searched for it this week
  final int totalGifts;
  final int likes;

  /// Episodes for each language this series was uploaded in.
  /// Dummy data for now; the server fills this in later.
  final Map<String, List<Episode>> episodesByLanguage;

  /// Creator's titles in other languages, e.g. {'Tamil': 'சிவா'}.
  final Map<String, String> secondaryTitles;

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
    this.createdAt,
    this.isOngoing = false,
    this.adsEnabled = true,
    this.secondaryTitles = const {},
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
    final list = episodesFor(language);
    return number >= 1 && number <= list.length ? list[number - 1] : null;
  }

  /// The title to show for a language: its secondary title if the creator
  /// gave one, otherwise the primary title.
  String titleFor(String language) => secondaryTitles[language] ?? title;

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

/// Builds dummy episodes for each language. Replace with server data later.
Map<String, List<Episode>> seedEpisodes(
  String seriesId,
  DateTime start,
  Map<String, int> counts,
) => {
  for (final lang in counts.keys)
    lang: [
      for (var n = 1; n <= counts[lang]!; n++)
        Episode(
          seriesId: seriesId,
          language: lang,
          number: n,
          title: 'Episode $n',
          publishedAt: start.add(Duration(days: 7 * (n - 1))),
        ),
    ],
};

final List<Story> dummyNovels = [
  Story(
    id: 'ring',
    title: 'Fellowship of the Ring',
    genre: ['Fantasy', 'Adventure'],
    subgenre: ['Quest', 'Found Family'],
    coverPath: 'assets/images/Novel_covers/thefellowshipofring.jpg',
    creator: 'Elda Thornwood',
    synopsis: 'A reluctant hobbit inherits a ring that must be carried across a dying land.',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
    weeklySearches: 1870,
    totalGifts: 340,
    likes: 412,
    episodesByLanguage: seedEpisodes('ring', DateTime(2026, 11, 28), {
      'English': 12,
      'Tamil': 4,
      'Hindi': 3,
    }),
  ),
  Story(
    id: 'pride',
    title: 'Pride and Prejudice',
    genre: ['Romance', 'Drama'],
    subgenre: ['Regency', 'Slow Burn'],
    coverPath: 'assets/images/Novel_covers/predgeandprodice.jpg',
    creator: 'Clara Ashby',
    synopsis: 'A proud heiress and a guarded gentleman misjudge each other through one English season.',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1260,
    weeklyReads: 860,
    weeklySearches: 1240,
    totalGifts: 210,
    likes: 380,
    episodesByLanguage: seedEpisodes('pride', DateTime(2026, 11, 28), {
      'English': 5,
      'Tamil': 3,
    }),
  ),
  Story(
    id: 'great',
    title: 'The Great Gatsby',
    genre: ['Drama', 'Mystery'],
    subgenre: ['Jazz Age', 'Tragedy'],
    coverPath: 'assets/images/Novel_covers/thegreatgratsy.jpg',
    creator: 'Leon Harrow',
    synopsis: 'A mysterious host throws lavish parties while chasing a love lost years ago.',
    createdAt: DateTime(2026, 10, 20),
    totalReads: 1100,
    weeklyReads: 1000,
    weeklySearches: 2430,
    totalGifts: 180,
    likes: 355,
    episodesByLanguage: seedEpisodes('great', DateTime(2026, 10, 20), {
      'English': 8,
      'French': 5,
    }),
  ),
  Story(
    id: 'bird',
    title: 'To Kill a Mockingbird',
    genre: ['Drama', 'Historical'],
    subgenre: ['Small Town', 'Courtroom'],
    coverPath: 'assets/images/Novel_covers/mockingbird.jpg',
    creator: 'Nora Whitlock',
    synopsis: 'A small-town lawyer defends an innocent man and teaches his children about courage.',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1300,
    weeklyReads: 800,
    weeklySearches: 980,
    totalGifts: 265,
    likes: 298,
    episodesByLanguage: seedEpisodes('bird', DateTime(2026, 10, 28), {
      'English': 10,
    }),
  ),
  Story(
    id: 'lostime',
    title: 'In Search of Lost Time',
    genre: ['Mystery', 'Thriller'],
    subgenre: ['Memory', 'Psychological'],
    coverPath: 'assets/images/Novel_covers/insearchoflasttime.jpg',
    creator: 'Émile Varenne',
    synopsis: 'A writer drifts through memories of love, art and time in a restless city.',
    createdAt: DateTime(2026, 11, 20),
    totalReads: 1500,
    weeklyReads: 1400,
    weeklySearches: 3120,
    totalGifts: 410,
    likes: 521,
    episodesByLanguage: seedEpisodes('lostime', DateTime(2026, 11, 20), {
      'English': 14,
      'French': 6,
    }),
  ),
  Story(
    id: 'march',
    title: 'Middlemarch',
    genre: ['Historical', 'Romance'],
    subgenre: ['Provincial Life', 'Politics'],
    coverPath: 'assets/images/Novel_covers/middlemarch.jpg',
    creator: 'Helen Maddox',
    synopsis: 'Doctors and dreamers in a provincial town chase reform while old debts pile up.',
    createdAt: DateTime(2026, 10, 8),
    totalReads: 1210,
    weeklyReads: 820,
    weeklySearches: 1560,
    totalGifts: 150,
    likes: 264,
    episodesByLanguage: seedEpisodes('march', DateTime(2026, 10, 8), {
      'English': 6,
    }),
  ),
  Story(
    id: 'moby',
    title: 'Moby Dick',
    genre: ['Adventure', 'Action'],
    subgenre: ['Sea Voyage', 'Obsession'],
    coverPath: 'assets/images/Novel_covers/mobydick.jpeg',
    creator: 'Thomas Rourke',
    synopsis: 'An obsessed captain hunts a white whale across every sea, and the crew pays the price.',
    createdAt: DateTime(2026, 11, 8),
    isOngoing: true,
    totalReads: 1180,
    weeklyReads: 1100,
    weeklySearches: 1690,
    totalGifts: 125,
    likes: 233,
    episodesByLanguage: seedEpisodes('moby', DateTime(2026, 11, 8), {
      'English': 10,
      'Spanish': 4,
    }),
  ),
  Story(
    id: 'years',
    title: 'One Hundred Years of Solitude',
    genre: ['Drama', 'Horror'],
    subgenre: ['Family Saga', 'Magical Realism'],
    coverPath: 'assets/images/Novel_covers/onehundredyearsofsoltide.jpg',
    creator: 'Lucía Montero',
    synopsis: 'Seven generations of one family live through love, war and a town that forgets itself.',
    createdAt: DateTime(2026, 11, 9),
    totalReads: 2040,
    weeklyReads: 1500,
    weeklySearches: 2890,
    totalGifts: 520,
    likes: 602,
    episodesByLanguage: seedEpisodes('years', DateTime(2026, 11, 9), {
      'English': 9,
      'Spanish': 9,
      'Portuguese': 5,
    }),
  ),
  Story(
    id: 'light',
    title: 'To the Lighthouse',
    genre: ['Drama', 'Slice of Life'],
    subgenre: ['Coming of Age', 'Modernist'],
    coverPath: 'assets/images/Novel_covers/tothelighthouse.jpg',
    creator: 'Vera Lindqvist',
    synopsis: 'A family\'s summer house becomes the stage for memory, loss and quiet hope.',
    createdAt: DateTime(2026, 9, 28),
    totalReads: 2980,
    weeklyReads: 500,
    weeklySearches: 760,
    totalGifts: 610,
    likes: 690,
    episodesByLanguage: seedEpisodes('light', DateTime(2026, 9, 28), {
      'English': 7,
    }),
  ),
  Story(
    id: '1984',
    title: '1984',
    genre: ['Sci-Fi', 'Thriller'],
    subgenre: ['Dystopia', 'Surveillance'],
    coverPath: 'assets/images/Novel_covers/1984.jpg',
    creator: 'Owen Blackwood',
    synopsis: 'In a surveillance state, one clerk secretly questions the Party\'s version of the truth.',
    createdAt: DateTime(2026, 10, 27),
    totalReads: 1130,
    weeklyReads: 930,
    weeklySearches: 2150,
    totalGifts: 195,
    likes: 318,
    episodesByLanguage: seedEpisodes('1984', DateTime(2026, 10, 27), {
      'English': 16,
      'Tamil': 8,
      'Hindi': 6,
      'Spanish': 6,
    }),
  ),
  Story(
    id: 'beloved',
    title: 'Beloved',
    genre: ['Historical', 'Horror'],
    subgenre: ['Ghost Story', 'Survival'],
    coverPath: 'assets/images/Novel_covers/beloved.jpg',
    creator: 'Ada Okafor',
    synopsis: 'A haunted house, a missing daughter and a past that refuses to stay buried.',
    createdAt: DateTime(2026, 8, 27),
    totalReads: 1330,
    weeklyReads: 1010,
    weeklySearches: 1110,
    totalGifts: 230,
    likes: 277,
    episodesByLanguage: seedEpisodes('beloved', DateTime(2026, 8, 27), {
      'English': 11,
    }),
  ),
  Story(
    id: 'don',
    title: 'Don Quixote',
    genre: ['Comedy', 'Adventure'],
    subgenre: ['Satire', 'Knight-errant'],
    coverPath: 'assets/images/Novel_covers/donquichottie.jpg',
    creator: 'Ricardo Salas',
    synopsis: 'An aging gentleman reads too many adventure tales and sets out to become a knight.',
    createdAt: DateTime(2026, 10, 26),
    totalReads: 1550,
    weeklyReads: 1040,
    weeklySearches: 2760,
    totalGifts: 300,
    likes: 444,
    episodesByLanguage: seedEpisodes('don', DateTime(2026, 10, 26), {
      'English': 13,
      'Spanish': 7,
    }),
  ),
  Story(
    id: 'frank',
    title: 'Frankenstein',
    genre: ['Horror', 'Sci-Fi'],
    subgenre: ['Gothic', 'Creation'],
    coverPath: 'assets/images/Novel_covers/frankenkeln.jpeg',
    creator: 'Mary Gresham',
    synopsis: 'A young scientist builds a living being and must face what he has created.',
    createdAt: DateTime(2026, 10, 21),
    totalReads: 1820,
    weeklyReads: 1380,
    weeklySearches: 1380,
    totalGifts: 480,
    likes: 499,
    episodesByLanguage: seedEpisodes('frank', DateTime(2026, 10, 21), {
      'English': 7,
      'German': 4,
    }),
  ),
  Story(
    id: 'ulysses',
    title: 'Ulysses',
    genre: ['Comedy', 'Slice of Life'],
    subgenre: ['Odyssey', 'Stream of Consciousness'],
    coverPath: 'assets/images/Novel_covers/ulysses.jpg',
    creator: 'Declan Quinn',
    synopsis: 'One ordinary day in Dublin, followed through the thoughts of three people.',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1930,
    weeklyReads: 1270,
    weeklySearches: 2070,
    totalGifts: 445,
    likes: 466,
    episodesByLanguage: seedEpisodes('ulysses', DateTime(2026, 10, 28), {
      'English': 9,
    }),
  ),
  Story(
    id: 'thelord',
    title: 'The Lord of the Rings',
    genre: ['Fantasy', 'Action'],
    subgenre: ['Epic Quest', 'Ancient Evil'],
    coverPath: 'assets/images/Novel_covers/thelordoftherings.gif',
    creator: 'Ian Stormwell',
    synopsis: 'A small hero must destroy a ring of power before its darkness takes the world.',
    createdAt: DateTime(2026, 10, 29),
    totalReads: 2070,
    weeklyReads: 1310,
    weeklySearches: 3390,
    totalGifts: 555,
    likes: 617,
    episodesByLanguage: seedEpisodes('thelord', DateTime(2026, 10, 29), {
      'English': 12,
      'Tamil': 6,
      'Hindi': 5,
      'Arabic': 3,
    }),
  ),
];

final List<Story> dummyComics = [
  Story(
    id: 'aot',
    title: 'Attack on Titan',
    genre: ['Action', 'Horror'],
    subgenre: ['Survival', 'Post-Apocalyptic'],
    coverPath: 'assets/images/Manga_covers/aot_v1.webp',
    isComic: true,
    creator: 'Kaito Mori',
    synopsis: 'Humanity lives behind giant walls until a breach brings the monsters inside.',
    createdAt: DateTime(2024, 11, 28),
    totalReads: 1240,
    weeklyReads: 880,
    weeklySearches: 2980,
    totalGifts: 390,
    likes: 388,
    episodesByLanguage: seedEpisodes('aot', DateTime(2024, 11, 28), {
      'English': 12,
      'Spanish': 6,
      'Indonesian': 4,
    }),
  ),
  Story(
    id: 'naruto',
    title: 'Naruto',
    genre: ['Action', 'School Life'],
    subgenre: ['Ninja Academy', 'Rivals'],
    coverPath: 'assets/images/Manga_covers/naruto_v72.jpeg',
    isComic: true,
    creator: 'Ren Takahashi',
    synopsis: 'A rebellious young ninja dreams of becoming Hokage and earning the village\'s respect.',
    createdAt: DateTime(2022, 11, 28),
    totalReads: 3000,
    weeklyReads: 1025,
    weeklySearches: 4200,
    totalGifts: 750,
    likes: 1450,
    episodesByLanguage: seedEpisodes('naruto', DateTime(2022, 11, 28), {
      'English': 15,
      'Tamil': 8,
      'Hindi': 5,
      'Indonesian': 6,
    }),
  ),
  Story(
    id: 'jjk',
    title: 'Jujutsu Kaisen',
    genre: ['Fantasy', 'Horror'],
    subgenre: ['Cursed Spirits', 'Magic School'],
    coverPath: 'assets/images/Manga_covers/jjk_v1.jpeg',
    isComic: true,
    creator: 'Sota Hayashi',
    synopsis: 'A student who swallows a cursed object joins a school that fights curses.',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 2010,
    weeklyReads: 960,
    weeklySearches: 3640,
    totalGifts: 670,
    likes: 1120,
    episodesByLanguage: seedEpisodes('jjk', DateTime(2026, 11, 28), {
      'English': 9,
      'Tamil': 4,
      'Hindi': 3,
    }),
  ),
  Story(
    id: 'look',
    title: 'Lookism',
    genre: ['Comedy', 'School Life'],
    subgenre: ['High School', 'Rivals'],
    coverPath: 'assets/images/Manhwa_covers/look_v16.jpeg',
    isComic: true,
    creator: 'Min-jun Park',
    synopsis: 'A bullied teen wakes up with a second body, and the school becomes his battleground.',
    createdAt: DateTime(2026, 11, 1),
    isOngoing: true,
    totalReads: 1020,
    weeklyReads: 905,
    weeklySearches: 1020,
    totalGifts: 90,
    likes: 98,
    episodesByLanguage: seedEpisodes('look', DateTime(2026, 11, 1), {
      'English': 10,
      'Tamil': 5,
      'Spanish': 3,
    }),
  ),
  Story(
    id: 'sl',
    title: 'Solo Leveling',
    genre: ['Action', 'Sci-Fi'],
    subgenre: ['Dungeon', 'Leveling Up'],
    coverPath: 'assets/images/Manhwa_covers/sl_v7.jpg',
    isComic: true,
    creator: 'Dong-hyun Choi',
    synopsis: 'The weakest hunter in the world gets a second chance and a system that levels him up.',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1490,
    weeklyReads: 1050,
    weeklySearches: 3880,
    totalGifts: 575,
    likes: 1340,
    episodesByLanguage: seedEpisodes('sl', DateTime(2026, 10, 28), {
      'English': 8,
      'Tamil': 5,
      'Hindi': 4,
      'Arabic': 3,
    }),
  ),
  Story(
    id: 'tog',
    title: 'Tower of God',
    genre: ['Fantasy', 'Mystery'],
    subgenre: ['Tower Climb', 'Hidden Truths'],
    coverPath: 'assets/images/Manhwa_covers/tog_v10.jpg',
    isComic: true,
    creator: 'Seo Jae-won',
    synopsis: 'A boy enters a mysterious tower to find his friend and climb toward his dream.',
    createdAt: DateTime(2025, 10, 28),
    totalReads: 1470,
    weeklyReads: 940,
    weeklySearches: 1480,
    totalGifts: 405,
    likes: 731,
    episodesByLanguage: seedEpisodes('tog', DateTime(2025, 10, 28), {
      'English': 14,
      'Tamil': 6,
      'Korean': 5,
    }),
  ),
  Story(
    id: 'batman',
    title: 'Batman',
    genre: ['Thriller', 'Action'],
    subgenre: ['Vigilante', 'Gotham'],
    coverPath: 'assets/images/Comic_covers/batman_v1.jpg',
    isComic: true,
    creator: 'Marcus Vale',
    synopsis: 'A billionaire trains in the dark to protect a city from the crime that took his parents.',
    createdAt: DateTime(2024, 10, 28),
    totalReads: 1410,
    weeklyReads: 790,
    weeklySearches: 1295,
    totalGifts: 135,
    likes: 189,
    episodesByLanguage: seedEpisodes('batman', DateTime(2024, 10, 28), {
      'English': 6,
      'French': 4,
    }),
  ),
  Story(
    id: 'maus',
    title: 'Maus',
    genre: ['Historical', 'Thriller'],
    subgenre: ['Holocaust Memoir', 'Family'],
    coverPath: 'assets/images/Comic_covers/maus_v1.jpg',
    isComic: true,
    creator: 'Eli Friedman',
    synopsis:
        'A cartoonist interviews his father about surviving the Holocaust.',
    createdAt: DateTime(2025, 10, 28),
    totalReads: 1280,
    weeklyReads: 910,
    weeklySearches: 1190,
    totalGifts: 165,
    likes: 226,
    episodesByLanguage: seedEpisodes('maus', DateTime(2025, 10, 28), {
      'English': 7,
    }),
  ),
  Story(
    id: 'watch',
    title: 'Watchman',
    genre: ['Thriller', 'Horror'],
    subgenre: ['Superheroes', 'Conspiracy'],
    coverPath: 'assets/images/Comic_covers/watchman_v1.jpg',
    isComic: true,
    creator: 'Jonah Reyes',
    synopsis: 'A masked vigilante returns after a decade to uncover a plot hidden in the city\'s past.',
    createdAt: DateTime(2024, 10, 28),
    totalReads: 1350,
    weeklyReads: 1130,
    weeklySearches: 1820,
    totalGifts: 220,
    likes: 463,
    episodesByLanguage: seedEpisodes('watch', DateTime(2024, 10, 28), {
      'English': 11,
    }),
  ),
  Story(
    id: 'devi',
    title: 'Devi',
    genre: ['Romance', 'Sci-Fi'],
    subgenre: ['Cyberpunk', 'Found Family'],
    coverPath: 'assets/images/Chithirakathai_cover/devi.jpg',
    isComic: true,
    creator: 'Anjali Rao',
    synopsis: 'In a neon future, a rogue programmer falls for an AI that dreams of freedom.',
    createdAt: DateTime(2026, 1, 28),
    totalReads: 1560,
    weeklyReads: 970,
    weeklySearches: 1930,
    totalGifts: 285,
    likes: 548,
    episodesByLanguage: seedEpisodes('devi', DateTime(2026, 1, 28), {
      'English': 9,
      'Tamil': 5,
      'Telugu': 4,
    }),
  ),
  Story(
    id: 'mayavi',
    title: 'Mayavi',
    genre: ['Comedy', 'Fantasy'],
    subgenre: ['Magical Mischief', 'Small Town'],
    coverPath: 'assets/images/Chithirakathai_cover/mayavi.jpeg',
    isComic: true,
    creator: 'Kiran Nair',
    synopsis: 'A village trickster uses illusions to pay off his debts and save his friends.',
    createdAt: DateTime(2023, 1, 28),
    totalReads: 1600,
    weeklyReads: 955,
    weeklySearches: 2340,
    totalGifts: 310,
    likes: 1010,
    episodesByLanguage: seedEpisodes('mayavi', DateTime(2023, 1, 28), {
      'English': 7,
      'Tamil': 4,
      'Malayalam': 3,
      'Kannada': 2,
    }),
  ),
  Story(
    id: 'shiva',
    title: 'Shiva',
    genre: ['Historical', 'Slice of Life'],
    subgenre: ['Mythology', 'Family Saga'],
    coverPath: 'assets/images/Chithirakathai_cover/shiva.jpg',
    isComic: true,
    creator: 'Meera Pillai',
    synopsis: 'The god Shiva\'s story unfolds across mountains, family and an ancient duty.',
    createdAt: DateTime(2026, 11, 12),
    isOngoing: true,
    totalReads: 2000,
    weeklyReads: 1580,
    weeklySearches: 3560,
    totalGifts: 640,
    likes: 1880,
    secondaryTitles: {'Tamil': 'சிவா'},
    episodesByLanguage: seedEpisodes('shiva', DateTime(2026, 11, 12), {
      'English': 10,
      'Tamil': 6,
      'Hindi': 4,
      'Bengali': 3,
    }),
  ),
  Story(
    id: 'texwiller',
    title: 'Tex Willer',
    genre: ['Adventure', 'Historical'],
    subgenre: ['Frontier', 'Outlaw Gang'],
    coverPath: 'assets/images/Chithirakathai_cover/tex_willer.jpg',
    isComic: true,
    creator: 'Luca Bonelli',
    synopsis: 'A lone ranger rides across a wild frontier to hunt down a ruthless outlaw gang.',
    createdAt: DateTime(2025, 10, 21),
    totalReads: 1900,
    weeklyReads: 1060,
    weeklySearches: 2510,
    totalGifts: 175,
    likes: 152,
    episodesByLanguage: seedEpisodes('texwiller', DateTime(2025, 10, 21), {
      'English': 12,
      'Portuguese': 6,
    }),
  ),
];
