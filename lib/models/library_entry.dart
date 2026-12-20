import 'story_model.dart';

enum LibraryFilter {
  reading('Reading'),
  bookmarks('Bookmarks'),
  downloads('Downloads'),
  completed('Completed'),
  subscribed('Subscribed'),
  unlocked('Unlocked');

  final String label;
  const LibraryFilter(this.label);
}

class LibraryEntry {
  final Story story;
  final int currentChapter; // 0 means not opened yet
  final int finishedChapters; // chapters read to 90% or more
  final int totalChapters;
  final bool isBookmarked;
  final DateTime? bookmarkedAt;
  final Set<int> downloadedChapters;
  final DateTime? downloadedAt;
  final DateTime? lastReadAt;
  final DateTime? completedAt;
  final double resumePercent;

  const LibraryEntry({
    required this.story,
    required this.currentChapter,
    required this.finishedChapters,
    required this.totalChapters,
    required this.isBookmarked,
    this.bookmarkedAt,
    this.downloadedChapters = const {},
    this.downloadedAt,
    this.lastReadAt,
    this.completedAt,
    this.resumePercent = 0,
  });

  bool get isDownloaded => downloadedChapters.isNotEmpty;

  bool get isCompleted => completedAt != null;

  bool get isReading => currentChapter > 0 && !isCompleted;

  double get progress => totalChapters == 0
      ? 0
      : (finishedChapters / totalChapters).clamp(0.0, 1.0);

  bool matches(LibraryFilter filter) {
    return switch (filter) {
      LibraryFilter.reading => isReading,
      LibraryFilter.bookmarks => isBookmarked,
      LibraryFilter.downloads => isDownloaded,
      LibraryFilter.completed => isCompleted,
      LibraryFilter.subscribed =>
        false, // built from subscriptions in the screen
      LibraryFilter.unlocked => false, // built from unlocks in the screen
    };
  }
}
