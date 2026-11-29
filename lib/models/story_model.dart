class Story {
  final String title;
  final String type;
  final String genre;
  final String coverPath;
  final bool isComic;
  final DateTime? createdAt;
  final int totalReads;
  final int weeklyReads;

  const Story({
    required this.title,
    required this.type,
    required this.genre,
    required this.coverPath,
    this.isComic = false,
    this.createdAt,
    this.totalReads = 0,
    this.weeklyReads = 0,
  });
}

final List<Story> dummyNovels = [
  Story(
    title: 'Fellowship of the Ring',
    type: 'Light Novels',
    genre: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/thefellowshipofring.jpg',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
  ),
  Story(
    title: 'Pride and Prejudice',
    type: 'Standard Novels',
    genre: 'Romance',
    coverPath: 'assets/images/Novel_covers/predgeandprodice.jpg',
    createdAt: DateTime(2026, 11, 28),
    totalReads: 1200,
    weeklyReads: 900,
  ),
  Story(
    title: 'The Great Gatsby',
    type: 'Short Stories',
    genre: 'Sci-Fi',
    coverPath: 'assets/images/Novel_covers/thegreatgratsy.jpg',
    createdAt: DateTime(2026, 10, 20),
    totalReads: 1100,
    weeklyReads: 1000,
  ),
  Story(
    title: 'To Kill a Mockingbird',
    type: 'Web Novels',
    genre: 'Adventure',
    coverPath: 'assets/images/Novel_covers/mockingbird.jpg',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1300,
    weeklyReads: 800,
  ),
  Story(
    title: 'In Search of Lost Time',
    type: 'Light Novels',
    genre: 'Thriller',
    coverPath: 'assets/images/Novel_covers/insearchoflasttime.jpg',
    createdAt: DateTime(2026, 11, 20),
    totalReads: 1500,
    weeklyReads: 1400,
  ),
  Story(
    title: 'Middlemarch',
    type: 'Standard Novels',
    genre: 'Action',
    coverPath: 'assets/images/Novel_covers/middlemarch.jpg',
    createdAt: DateTime(2026, 10, 8),
    totalReads: 1200,
    weeklyReads: 800,
  ),
  Story(
    title: 'Moby Dick',
    type: 'Short Stories',
    genre: 'Comedy',
    coverPath: 'assets/images/Novel_covers/mobydick.jpeg',
    createdAt: DateTime(2026, 11, 8),
    totalReads: 1200,
    weeklyReads: 1100,
  ),
  Story(
    title: 'One Hundred Years of Solitude',
    type: 'Web Novels',
    genre: 'Horror',
    coverPath: 'assets/images/Novel_covers/onehundredyearsofsoltide.jpg',
    createdAt: DateTime(2026, 11, 9),
    totalReads: 2000,
    weeklyReads: 1500,
  ),
  Story(
    title: 'To the Lighthouse',
    type: 'Light Novels',
    genre: 'Historical',
    coverPath: 'assets/images/Novel_covers/tothelighthouse.jpg',
    createdAt: DateTime(2026, 9, 28),
    totalReads: 3000,
    weeklyReads: 500,
  ),
  Story(
    title: '1984',
    type: 'Standard Novels',
    genre: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/1984.jpg',
    createdAt: DateTime(2026, 10, 27),
    totalReads: 1100,
    weeklyReads: 900,
  ),
  Story(
    title: 'Beloved',
    type: 'Short Stories',
    genre: 'Romance',
    coverPath: 'assets/images/Novel_covers/beloved.jpg',
    createdAt: DateTime(2026, 8, 27),
    totalReads: 1300,
    weeklyReads: 1000,
  ),
  Story(
    title: 'Don Quixote',
    type: 'Web Novels',
    genre: 'Sci-Fi',
    coverPath: 'assets/images/Novel_covers/donquichottie.jpg',
    createdAt: DateTime(2026, 10, 26),
    totalReads: 1500,
    weeklyReads: 1000,
  ),
  Story(
    title: 'Frankenstein',
    type: 'Light Novels',
    genre: 'Adventure',
    coverPath: 'assets/images/Novel_covers/frankenkeln.jpeg',
    createdAt: DateTime(2026, 10, 21),
    totalReads: 1800,
    weeklyReads: 1400,
  ),
  Story(
    title: 'Ulysses',
    type: 'Standard Novels',
    genre: 'Thriller',
    coverPath: 'assets/images/Novel_covers/ulysses.jpg',
    createdAt: DateTime(2026, 10, 28),
    totalReads: 1900,
    weeklyReads: 1300,
  ),
  Story(
    title: 'The Lord of the Rings',
    type: 'Short Stories',
    genre: 'Action',
    coverPath: 'assets/images/Novel_covers/thelordoftherings.gif',
    createdAt: DateTime(2026, 10, 29),
    totalReads: 2000,
    weeklyReads: 1300,
  ),
];
