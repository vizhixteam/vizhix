import '../models/story_model.dart';

/// The only place the app gets its series.
/// When the server is ready, change these bodies to network calls.
class StoryRepository {
  List<Story> all() => [...dummyNovels, ...dummyComics];

  Story? byId(String id) {
    for (final s in all()) {
      if (s.id == id) return s;
    }
    return null;
  }
}

final storyRepository = StoryRepository();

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
