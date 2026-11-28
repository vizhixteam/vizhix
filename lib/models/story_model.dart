class Story {
  final String title;
  final String genre1;
  final String genre2;
  final String coverPath;
  final bool isComic;

  const Story({
    required this.title,
    required this.genre1,
    required this.genre2,
    required this.coverPath,
    this.isComic = false,
  });
}

const List<Story> dummyNovels = [
  Story(
    title: 'Fellowship of the Ring',
    genre1: 'Fantasy',
    genre2: 'Adventure',
    coverPath: 'assets/images/Novel_covers/thefellowshipofring.jpg',
  ),
  Story(
    title: 'Pride and Prejudice',
    genre1: 'Romance',
    genre2: 'Comedy',
    coverPath: 'assets/images/Novel_covers/predgeandprodice.jpg',
  ),
  Story(
    title: 'The Great Gatsby',
    genre1: 'Historical',
    genre2: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/thegreatgratsy.jpg',
  ),
  Story(
    title: 'To Kill a Mockingbird',
    genre1: 'Horror',
    genre2: 'Comedy',
    coverPath: 'assets/images/Novel_covers/mockingbird.jpg',
  ),
  Story(
    title: 'In Search of Lost Time',
    genre1: 'Romance',
    genre2: 'Comedy',
    coverPath: 'assets/images/Novel_covers/insearchoflasttime.jpg',
  ),
  Story(
    title: 'Middlemarch',
    genre1: 'Historical',
    genre2: 'Adventure',
    coverPath: 'assets/images/Novel_covers/middlemarch.jpg',
  ),
  Story(
    title: 'Moby Dick',
    genre1: 'Adventure',
    genre2: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/mobydick.jpeg',
  ),
  Story(
    title: 'One Hundred Years of Solitude',
    genre1: 'Fantasy',
    genre2: 'Adventure',
    coverPath: 'assets/images/Novel_covers/onehundredyearsofsoltide.jpg',
  ),
  Story(
    title: 'To the Lighthouse',
    genre1: 'Romance',
    genre2: 'Thriller',
    coverPath: 'assets/images/Novel_covers/tothelighthouse.jpg',
  ),
  Story(
    title: '1984',
    genre1: 'Fantasy',
    genre2: 'Historical',
    coverPath: 'assets/images/Novel_covers/1984.jpg',
  ),
  Story(
    title: 'Beloved',
    genre1: 'Historical',
    genre2: 'Horror',
    coverPath: 'assets/images/Novel_covers/beloved.jpg',
  ),
  Story(
    title: 'Don Quixote',
    genre1: 'Adventure',
    genre2: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/donquichottie.jpg',
  ),
  Story(
    title: 'Frankenstein',
    genre1: 'Horror',
    genre2: 'Fantasy',
    coverPath: 'assets/images/Novel_covers/frankenkeln.jpeg',
  ),
  Story(
    title: 'Ulysses',
    genre1: 'Historical',
    genre2: 'Historical',
    coverPath: 'assets/images/Novel_covers/ulysses.jpg',
  ),
  Story(
    title: 'The Lord of the Rings',
    genre1: 'Fantasy',
    genre2: 'Romance',
    coverPath: 'assets/images/Novel_covers/thelordoftherings.gif',
  ),
];
