import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'story_details_screen.dart';
import 'story_reader_screen.dart';

enum LibraryFilter {
  reading('Reading'),
  bookmarks('Bookmarks'),
  downloads('Downloads'),
  completed('Completed');

  final String label;
  const LibraryFilter(this.label);
}

class LibraryEntry {
  final Story story;
  final int currentChapter; // 0 means not opened yet
  final int totalChapters;
  final bool isBookmarked;
  final bool isDownloaded;

  const LibraryEntry({
    required this.story,
    required this.currentChapter,
    required this.totalChapters,
    required this.isBookmarked,
    required this.isDownloaded,
  });

  double get progress => totalChapters == 0
      ? 0
      : (currentChapter / totalChapters).clamp(0.0, 1.0);

  bool get isCompleted => totalChapters > 0 && currentChapter >= totalChapters;

  bool get isReading => currentChapter > 0 && !isCompleted;

  bool matches(LibraryFilter filter) {
    return switch (filter) {
      LibraryFilter.reading => isReading,
      LibraryFilter.bookmarks => isBookmarked,
      LibraryFilter.downloads => isDownloaded,
      LibraryFilter.completed => isCompleted,
    };
  }
}

// Sample data. Replace with your saved reading state when you have it.
List<LibraryEntry> _sampleLibraryEntries() {
  final stories = [...dummyNovels, ...dummyComics];
  const samples = [
    (current: 4, total: 12, bookmarked: true, downloaded: false),
    (current: 12, total: 12, bookmarked: false, downloaded: true),
    (current: 0, total: 8, bookmarked: true, downloaded: true),
    (current: 3, total: 10, bookmarked: false, downloaded: true),
    (current: 20, total: 20, bookmarked: false, downloaded: false),
  ];

  return [
    for (var i = 0; i < stories.length; i++)
      LibraryEntry(
        story: stories[i],
        currentChapter: samples[i % samples.length].current,
        totalChapters: samples[i % samples.length].total,
        isBookmarked: samples[i % samples.length].bookmarked,
        isDownloaded: samples[i % samples.length].downloaded,
      ),
  ];
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  LibraryFilter _filter = LibraryFilter.reading;
  final List<LibraryEntry> _entries = _sampleLibraryEntries();

  @override
  Widget build(BuildContext context) {
    final visible = _entries.where((e) => e.matches(_filter)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Library', style: AppTextStyles.screenTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search your library',
            onPressed: () {}, // TODO: search within library
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Downloads',
            onPressed: () => setState(() => _filter = LibraryFilter.downloads),
          ),
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort',
            onPressed: () {}, // TODO: sort options
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterRow(),
          Expanded(
            child: visible.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildEntryCard(visible[index]),
                  ),
          ),
        ],
      ),
    );
  }

  // ---------- Filter pills ----------

  Widget _buildFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16, top: 8, right: 8),
        itemCount: LibraryFilter.values.length,
        itemBuilder: (context, index) {
          final filter = LibraryFilter.values[index];
          final selected = _filter == filter;
          return GestureDetector(
            onTap: () => setState(() => _filter = filter),
            child: Container(
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.pureWhite : AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                filter.label,
                style: AppTextStyles.bodyText.copyWith(
                  fontSize: 13,
                  color: selected ? AppColors.background : AppColors.primaryText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------- Entry card ----------

  Widget _buildEntryCard(LibraryEntry entry) {
    final story = entry.story;
    final accent = story.isComic ? AppColors.comics : AppColors.novels;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                story.coverPath,
                width: 72,
                height: 100,
                fit: BoxFit.cover,
                cacheWidth: 200,
              ),
            ),
            const SizedBox(width: 12),

            // Title, genres, status, progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyText.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryText,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    story.genre.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _statusText(entry),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                      if (entry.isDownloaded)
                        Icon(
                          Icons.download_done_rounded,
                          size: 14,
                          color: AppColors.secondaryText,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: entry.progress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            Column(
              children: [
                GestureDetector(
                  onTap: () => _openReader(entry),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Icon(
                  entry.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 20,
                  color: entry.isBookmarked ? accent : AppColors.secondaryText,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Helpers ----------

  String _statusText(LibraryEntry entry) {
    if (entry.isCompleted) return 'Completed';
    if (entry.currentChapter == 0) return 'Unopened';
    final unit = entry.story.isComic ? 'Episode' : 'Chapter';
    return '$unit ${entry.currentChapter} / ${entry.totalChapters}';
  }

  void _openReader(LibraryEntry entry) {
    // Resume at the current chapter; start at 1 if not opened or already finished.
    final chapter = (entry.currentChapter == 0 || entry.isCompleted)
        ? 1
        : entry.currentChapter;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: entry.story,
          chapterNumber: chapter,
          isImageChapter: entry.story.isComic,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text(
        'Nothing in ${_filter.label} yet',
        style: TextStyle(color: AppColors.secondaryText),
      ),
    );
  }
}