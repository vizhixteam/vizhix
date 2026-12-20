class Story {
  final String id;
  final String title;
  final List<String> genre;
  final List<String> subgenre;
  final String coverPath;
  final bool isComic;
  final DateTime? createdAt;
  final int totalReads;
  final int weeklyReads;
  final int totalChapters; // field
  final int totalFlames;
  final String? creator; // null until you have real data
  bool isImageChapter(int chapter) => isComic;
  final bool isOngoing; // true = still releasing (early access)
  final int freeEpisodes; // episodes free before the paywall
  final bool adsEnabled; // creator allows watch-an-ad unlocks
  final String? synopsis; // real description, null until you have one
  final int likes; // total story likes (base count from the server)

  /// Comics are image chapters. Novels are always text.
  /// Placeholder: one chapter per week after the series was created.
  /// Replace with the real release date from the server later.
  DateTime releaseDate(int chapter) => (createdAt ?? DateTime(2026, 1, 1)).add(
    Duration(days: 7 * (chapter - 1)),
  );

  const Story({
    required this.id,
    required this.title,
    required this.genre,
    required this.subgenre,
    required this.coverPath,
    this.isComic = false,
    this.createdAt,
    this.totalReads = 0,
    this.weeklyReads = 0,
    this.totalChapters = 5,
    this.creator,
    this.totalFlames = 0,
    this.isOngoing = false,
    this.freeEpisodes = 10,
    this.adsEnabled = true,
    this.synopsis,
    this.likes = 0,
  });

  String get primaryGenre => genre.isEmpty ? '' : genre.first;
  String get creatorName => creator ?? (isComic ? 'Jane Doe' : 'John Smith');

  /// The real synopsis if set, otherwise a short placeholder.
  String get summary =>
      synopsis ??
      'Step into the world of $title. Follow unforgettable characters through twists of fate, hidden secrets, and extraordinary adventures.';
}

final List<Story> dummyNovels = [
  Story(
    id: 'ring',
    title: 'Fellowship of the Ring',
    genre: ['Fantasy', 'Adventure'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/thefellowshipofring.jpg',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
  ),
  Story(
    id: 'pride',
    title: 'Pride and Prejudice',
    genre: ['Romance'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/predgeandprodice.jpg',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
  ),
  Story(
    id: 'great',
    title: 'The Great Gatsby',
    genre: ['Sci-Fi', 'Adventure'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/thegreatgratsy.jpg',
    createdAt: DateTime(2026, 10, 20),
    totalReads: 1100,
    weeklyReads: 1000,
  ),
  Story(
    id: 'bird',
    title: 'To Kill a Mockingbird',
    genre: ['Adventure', 'Historical'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/mockingbird.jpg',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1300,
    weeklyReads: 800,
  ),
  Story(
    id: 'lostime',
    title: 'In Search of Lost Time',
    genre: ['Thriller', 'Romance'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/insearchoflasttime.jpg',
    createdAt: DateTime(2026, 11, 20),
    totalReads: 1500,
    weeklyReads: 1400,
  ),
  Story(
    id: 'march',
    title: 'Middlemarch',
    genre: ['Action', 'Historical'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/middlemarch.jpg',
    createdAt: DateTime(2026, 10, 8),
    totalReads: 1200,
    weeklyReads: 800,
  ),
  Story(
    id: 'moby',
    title: 'Moby Dick',
    genre: ['Comedy', 'Fantasy'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/mobydick.jpeg',
    createdAt: DateTime(2026, 11, 8),
    totalChapters: 10,
    isOngoing: true,
    totalReads: 1200,
    weeklyReads: 1100,
    creator: 'J.R.R. Tolkien',
  ),
  Story(
    id: 'years',
    title: 'One Hundred Years of Solitude',
    genre: ['Horror', 'Romance'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/onehundredyearsofsoltide.jpg',
    createdAt: DateTime(2026, 11, 9),
    totalReads: 2000,
    weeklyReads: 1500,
    creator: 'J.R.R. Tolkien',
  ),
  Story(
    id: 'light',
    title: 'To the Lighthouse',
    genre: ['Historical', 'Adventure'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/tothelighthouse.jpg',
    createdAt: DateTime(2026, 9, 28),
    totalReads: 3000,
    weeklyReads: 500,
  ),
  Story(
    id: '1984',
    title: '1984',
    genre: ['Fantasy', 'Sci-Fi'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/1984.jpg',
    createdAt: DateTime(2026, 10, 27),
    totalChapters: 16,
    totalReads: 1100,
    weeklyReads: 900,
  ),
  Story(
    id: 'beloved',
    title: 'Beloved',
    genre: ['Romance', 'Historical'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/beloved.jpg',
    createdAt: DateTime(2026, 8, 27),
    totalReads: 1300,
    weeklyReads: 1000,
  ),
  Story(
    id: 'don',
    title: 'Don Quixote',
    genre: ['Sci-Fi', 'Comedy'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/donquichottie.jpg',
    createdAt: DateTime(2026, 10, 26),
    totalReads: 1500,
    weeklyReads: 1000,
  ),
  Story(
    id: 'frank',
    title: 'Frankenstein',
    genre: ['Adventure', 'Horror'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/frankenkeln.jpeg',
    createdAt: DateTime(2026, 10, 21),
    totalReads: 1800,
    weeklyReads: 1400,
    creator: 'J.R.R. Tolkien',
  ),
  Story(
    id: 'ulysses',
    title: 'Ulysses',
    genre: ['Thriller', 'Romance'],
    subgenre: ['Romance', 'Slice of Life'],
    coverPath: 'assets/images/Novel_covers/ulysses.jpg',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1900,
    weeklyReads: 1300,
  ),
  Story(
    id: 'thelord',
    title: 'The Lord of the Rings',
    subgenre: ['Romance', 'Slice of Life'],
    genre: ['Action', 'Fantasy'],
    coverPath: 'assets/images/Novel_covers/thelordoftherings.gif',
    createdAt: DateTime(2026, 10, 29),
    totalReads: 2000,
    weeklyReads: 1300,
  ),
];

final List<Story> dummyComics = [
  Story(
    id: 'aot',
    title: 'Attack on Titan',
    genre: ['Action', 'Fantasy'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manga_covers/aot_v1.webp',
    isComic: true,
    createdAt: DateTime(2024, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
  ),
  Story(
    id: 'naruto',
    title: 'Naruto',
    genre: ['Fantasy', 'Action'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manga_covers/naruto_v72.jpeg',
    isComic: true,
    likes: 67,
    createdAt: DateTime(2022, 11, 28),
    totalChapters: 15, // completed: episodes 11 to 15 are locked
    totalReads: 3000,
    weeklyReads: 1000,
  ),
  Story(
    id: 'jjk',
    title: 'Jujutsu Kaisen',
    genre: ['Fantasy', 'Action'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manga_covers/jjk_v1.jpeg',
    isComic: true,
    createdAt: DateTime(2026, 11, 28),
    likes: 48,
    totalReads: 2000,
    weeklyReads: 900,
  ),
  Story(
    id: 'look',
    title: 'Lookism',
    genre: ['Comedy', 'Fantasy'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manhwa_covers/look_v16.jpeg',
    isComic: true,
    totalChapters: 10,
    isOngoing: true,
    likes: 28,
    createdAt: DateTime(2026, 11, 1),
    totalReads: 1000,
    weeklyReads: 900,
  ),
  Story(
    id: 'sl',
    title: 'Solo Leveling',
    genre: ['Action', 'Fantasy'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manhwa_covers/sl_v7.jpg',
    isComic: true,
    likes: 39,
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1500,
    weeklyReads: 1000,
  ),
  Story(
    id: 'tog',
    title: 'Tower of God',
    genre: ['Fantasy', 'Action'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Manhwa_covers/tog_v10.jpg',
    isComic: true,
    createdAt: DateTime(2025, 10, 28),
    totalReads: 1500,
    weeklyReads: 900,
  ),
  Story(
    id: 'batman',
    title: 'Batman',
    genre: ['Thriller', 'Sci-Fi'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Comic_covers/batman_v1.jpg',
    isComic: true,
    createdAt: DateTime(2024, 10, 28),
    totalReads: 1500,
    weeklyReads: 800,
  ),
  Story(
    id: 'maus',
    title: 'Maus',
    genre: ['Slice of Life', 'Historical'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Comic_covers/maus_v1.jpg',
    isComic: true,
    createdAt: DateTime(2025, 10, 28),
    totalReads: 1300,
    weeklyReads: 900,
  ),
  Story(
    id: 'watch',
    title: 'Watchman',
    genre: ['Horror', 'Thriller'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Comic_covers/watchman_v1.jpg',
    isComic: true,
    createdAt: DateTime(2024, 10, 28),
    totalReads: 1300,
    weeklyReads: 1000,
  ),
  Story(
    id: 'devi',
    title: 'Devi',
    genre: ['Sci-Fi', 'Romance'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Chithirakathai_cover/devi.jpg',
    isComic: true,
    createdAt: DateTime(2026, 1, 28),
    totalReads: 1500,
    weeklyReads: 900,
  ),
  Story(
    id: 'mayavi',
    title: 'Mayavi',
    genre: ['Comedy', 'Fantasy'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Chithirakathai_cover/mayavi.jpeg',
    isComic: true,
    createdAt: DateTime(2023, 1, 28),
    totalReads: 1500,
    weeklyReads: 900,
  ),
  Story(
    id: 'shiva',
    title: 'Shiva',
    genre: ['Slice of Life', 'Historical'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Chithirakathai_cover/shiva.jpg',
    isComic: true,
    totalChapters: 10,
    isOngoing: true,
    createdAt: DateTime(2026, 11, 12),
    totalReads: 2000,
    weeklyReads: 1500,
  ),
  Story(
    id: 'texwiller',
    title: 'Tex Willer',
    genre: ['Thriller', 'Sci-Fi'],
    subgenre: ['Virtual Reality', 'Slice of Life'],
    coverPath: 'assets/images/Chithirakathai_cover/tex_willer.jpg',
    isComic: true,
    createdAt: DateTime(2025, 10, 21),
    totalReads: 1900,
    weeklyReads: 1000,
  ),
];

/// Same type only (novel → novels, comic → comics).
/// Series sharing the most genres come first, then the rest by total reads.
List<Story> similarStories(Story story, {int limit = 15}) {
  int score(Story s) => s.genre.where(story.genre.contains).length;

  final pool = story.isComic ? dummyComics : dummyNovels;

  final others = pool.where((s) => s.id != story.id).toList()
    ..sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      return byScore != 0 ? byScore : b.totalReads.compareTo(a.totalReads);
    });

  return others.take(limit).toList();
}
