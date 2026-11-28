class Story {
  final String title;
  final String genre;
  final String chapterText;
  final String coverPath;
  final bool isComic;

  const Story({
    required this.title,
    required this.genre,
    required this.chapterText,
    required this.coverPath,
    this.isComic = false,
  });
}

const List<Story> dummyNovels = [
  Story(
    title: 'Fellowship of the Ring',
    genre: 'Fantasy',
    chapterText: 'Chapter 12',
    coverPath: 'assets/images/Novel_covers/thefellowshipofring.jpg',
  ),
  Story(
    title: 'Pride and Prejudice',
    genre: 'Romance',
    chapterText: 'Chapter 5',
    coverPath: 'assets/images/Novel_covers/predgeandprodice.jpg',
  ),
  Story(
    title: 'The Great Gatsby',
    genre: 'Historical',
    chapterText: 'Chapter 3',
    coverPath: 'assets/images/Novel_covers/thegreatgratsy.jpg',
  ),
  Story(
    title: 'To Kill a Mockingbird',
    genre: 'Horror',
    chapterText: 'Chapter 8',
    coverPath: 'assets/images/Novel_covers/mockingbird.jpg',
  ),
  Story(
    title: 'In Search of Lost Time',
    genre: 'Romance',
    chapterText: 'Chapter 10',
    coverPath: 'assets/images/Novel_covers/insearchoflasttime.jpg',
  ),
  Story(
    title: 'Middlemarch',
    genre: 'Historical',
    chapterText: 'Chapter 7',
    coverPath: 'assets/images/Novel_covers/middlemarch.jpg',
  ),
  Story(
    title: 'Moby Dick',
    genre: 'Adventure',
    chapterText: 'Chapter 15',
    coverPath: 'assets/images/Novel_covers/mobydick.jpeg',
  ),
  Story(
    title: 'One Hundred Years of Solitude',
    genre: 'Fantasy',
    chapterText: 'Chapter 20',
    coverPath: 'assets/images/Novel_covers/onehundredyearsofsoltide.jpg',
  ),
  Story(
    title: 'To the Lighthouse',
    genre: 'Romance',
    chapterText: 'Chapter 25',
    coverPath: 'assets/images/Novel_covers/tothelighthouse.jpg',
  ),
  Story(
    title: '1984',
    genre: 'Fantasy',
    chapterText: 'Chapter 30',
    coverPath: 'assets/images/Novel_covers/1984.jpg',
  ),
  Story(
    title: 'Beloved',
    genre: 'Historical',
    chapterText: 'Chapter 35',
    coverPath: 'assets/images/Novel_covers/beloved.jpg',
  ),
  Story(
    title: 'Don Quixote',
    genre: 'Adventure',
    chapterText: 'Chapter 40',
    coverPath: 'assets/images/Novel_covers/donquichottie.jpg',
  ),
  Story(
    title: 'Frankenstein',
    genre: 'Horror',
    chapterText: 'Chapter 45',
    coverPath: 'assets/images/Novel_covers/frankenkeln.jpeg',
  ),
  Story(
    title: 'Ulysses',
    genre: 'Historical',
    chapterText: 'Chapter 50',
    coverPath: 'assets/images/Novel_covers/ulysses.jpg',
  ),
  Story(
    title: 'The Lord of the Rings',
    genre: 'Fantasy',
    chapterText: 'Chapter 55',
    coverPath: 'assets/images/Novel_covers/thelordoftherings.gif',
  ),
];
