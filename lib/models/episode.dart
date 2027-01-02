/// One episode (or chapter) in one language. The server will return this shape.
class Episode {
  final String seriesId; // joins to Story.id
  final String language; // joins to the language choice
  final int number; // episode or chapter number, starting at 1
  final String title;
  final String? synopsis;
  final DateTime publishedAt;
  final String? thumbnailPath; // storage path, like the series cover

  const Episode({
    required this.seriesId,
    required this.language,
    required this.number,
    required this.title,
    required this.publishedAt,
    this.synopsis,
    this.thumbnailPath,
  });
}