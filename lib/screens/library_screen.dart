import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'story_details_screen.dart';
import 'story_reader_screen.dart';
import '../data/download_queue.dart';

enum LibraryFilter {
  reading('Reading'),
  bookmarks('Bookmarks'),
  downloads('Downloads'),
  completed('Completed');

  final String label;
  const LibraryFilter(this.label);
}

enum _SortMode {
  recent('Latest first'),
  title('Title A to Z');

  final String label;
  const _SortMode(this.label);
}

class LibraryEntry {
  final Story story;
  final int currentChapter; // 0 means not opened yet
  final int totalChapters;
  bool isBookmarked;
  final Set<int> downloadedChapters; // e.g. {1, 2, 3}
  final DateTime? lastReadAt;
  DateTime? bookmarkedAt;
  final DateTime? downloadedAt; // when the most recent chapter was saved
  final DateTime? completedAt;

  LibraryEntry({
    required this.story,
    required this.currentChapter,
    required this.totalChapters,
    required this.isBookmarked,
    this.downloadedChapters = const {},
    this.lastReadAt,
    this.bookmarkedAt,
    this.downloadedAt,
    this.completedAt,
  });

  bool get isDownloaded => downloadedChapters.isNotEmpty;

  double get progress =>
      totalChapters == 0 ? 0 : (currentChapter / totalChapters).clamp(0.0, 1.0);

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
List<LibraryEntry> sampleLibraryEntries() {
  final stories = [...dummyNovels, ...dummyComics];
  final now = DateTime.now();

  const samples = [
    (current: 4, total: 12, bookmarked: true, downloads: {1, 2, 3}),
    (current: 12, total: 12, bookmarked: false, downloads: {10, 11, 12}),
    (current: 0, total: 8, bookmarked: true, downloads: {1, 2}),
    (current: 3, total: 10, bookmarked: false, downloads: {1, 2, 3, 4}),
    (current: 20, total: 20, bookmarked: false, downloads: <int>{}),
  ];

  return [
    for (var i = 0; i < stories.length; i++)
      () {
        final s = samples[i % samples.length];
        return LibraryEntry(
          story: stories[i],
          currentChapter: s.current,
          totalChapters: s.total,
          isBookmarked: s.bookmarked,
          downloadedChapters: s.downloads,
          lastReadAt: now.subtract(Duration(hours: i * 5)),
          bookmarkedAt: now.subtract(Duration(days: i * 2)),
          downloadedAt: s.downloads.isEmpty
              ? null
              : now.subtract(Duration(days: i * 3)),
          completedAt: s.current >= s.total
              ? now.subtract(Duration(days: i))
              : null,
        );
      }(),
  ];
}

// Sample data. Replace with your real download queue later.

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  LibraryFilter _filter = LibraryFilter.reading;
  _SortMode _sortMode = _SortMode.recent;
  final List<LibraryEntry> _entries = sampleLibraryEntries();

  // Delete mode
  bool _selecting = false;
  final Set<LibraryEntry> _selected = {};

  @override
  Widget build(BuildContext context) {
    final visible = _sortFor(
      _filter,
      _entries.where((e) => e.matches(_filter)).toList(),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: _selecting
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Cancel',
                onPressed: _cancelSelection,
              )
            : null,
        title: _selecting
            ? Text('${_selected.length} selected')
            : const Text('Library', style: AppTextStyles.screenTitle),
        actions: [
          IconButton(
            icon: Icon(
              _selecting ? Icons.delete_rounded : Icons.delete_outline_rounded,
            ),
            tooltip: _selecting ? 'Delete selected' : 'Delete',
            onPressed: _selecting
                ? (_selected.isEmpty ? null : _confirmDelete)
                : _startSelection,
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Current downloads',
            onPressed: _openDownloadingSheet,
          ),
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort',
            onPressed: _openSortSheet,
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: visible.isEmpty ? 2 : visible.length + 1,
        separatorBuilder: (context, index) => index == 0
            ? const SizedBox(height: 8)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
        itemBuilder: (context, index) {
          // First item: filter pills, so they scroll with the list
          if (index == 0) return _buildFilterRow();

          if (visible.isEmpty) return _buildEmptyState();

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildEntryCard(visible[index - 1]),
          );
        },
      ),
    );
  }

  // ---------- Filter, sort ----------

  void _setFilter(LibraryFilter filter) {
    setState(() {
      _filter = filter;
      _selected.clear();
      _selecting = false;
    });
  }

  List<LibraryEntry> _sortFor(LibraryFilter filter, List<LibraryEntry> items) {
    final sorted = [...items];

    if (_sortMode == _SortMode.title) {
      sorted.sort(
        (a, b) =>
            a.story.title.toLowerCase().compareTo(b.story.title.toLowerCase()),
      );
    } else {
      sorted.sort(
        (a, b) => _sortDate(b, filter).compareTo(_sortDate(a, filter)),
      );
    }
    return sorted;
  }

  DateTime _sortDate(LibraryEntry entry, LibraryFilter filter) {
    final date = switch (filter) {
      LibraryFilter.reading => entry.lastReadAt,
      LibraryFilter.bookmarks => entry.bookmarkedAt,
      LibraryFilter.downloads => entry.downloadedAt,
      LibraryFilter.completed => entry.completedAt,
    };
    return date ?? DateTime(2000);
  }

  void _openSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in _SortMode.values)
              ListTile(
                title: Text(mode.label),
                trailing: _sortMode == mode
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () {
                  setState(() => _sortMode = mode);
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openDownloadingSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListenableBuilder(
          listenable: downloadQueue,
          builder: (context, _) {
            final tasks = downloadQueue.tasks;
            final hasFinished = tasks.any(
              (t) => t.status != DownloadStatus.downloading,
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Downloads',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (hasFinished)
                        TextButton(
                          onPressed: downloadQueue.clearFinished,
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No downloads in progress',
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final task in tasks) _downloadRow(task),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _downloadRow(DownloadTask task) {
    final unit = task.story.isComic ? 'Episode' : 'Chapter';
    final statusText = switch (task.status) {
      DownloadStatus.downloading => '${(task.progress * 100).round()}%',
      DownloadStatus.done => 'Downloaded',
      DownloadStatus.cancelled => 'Cancelled',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset(
              task.story.coverPath,
              width: 40,
              height: 56,
              fit: BoxFit.cover,
              cacheWidth: 120,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.story.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$unit ${task.chapter} · $statusText',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                if (task.status == DownloadStatus.downloading) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: task.progress,
                      minHeight: 3,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          switch (task.status) {
            DownloadStatus.downloading => IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Cancel',
              onPressed: () => downloadQueue.cancel(task),
            ),
            DownloadStatus.cancelled => IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Retry',
              onPressed: () => downloadQueue.retry(task),
            ),
            DownloadStatus.done => const Icon(
              Icons.download_done_rounded,
              color: AppColors.pureWhite,
            ),
          },
        ],
      ),
    );
  }

  // ---------- Delete mode ----------

  void _startSelection() {
    setState(() {
      _selecting = true;
      _selected.clear();
    });
  }

  void _cancelSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _toggleSelect(LibraryEntry entry) {
    setState(() {
      if (!_selected.remove(entry)) _selected.add(entry);
    });
  }

  Future<void> _confirmDelete() async {
    final count = _selected.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove $count from Library?'),
        content: const Text(
          'This removes the series from your Library, along with its reading progress and bookmark. Its downloaded chapters will also be deleted from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _entries.removeWhere(_selected.contains);
      _selected.clear();
      _selecting = false;
    });
  }

  // ---------- Bookmarks ----------

  void _toggleBookmark(LibraryEntry entry) {
    setState(() {
      entry.isBookmarked = !entry.isBookmarked;
      entry.bookmarkedAt = entry.isBookmarked
          ? DateTime.now()
          : entry.bookmarkedAt;
    });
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
            onTap: () => _setFilter(filter),
            child: Container(
              height: 36,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.pureWhite
                    : AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                filter.label,
                style: AppTextStyles.bodyText.copyWith(
                  fontSize: 13,
                  color: selected
                      ? AppColors.background
                      : AppColors.primaryText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------- Entry row ----------

  Widget _buildEntryCard(LibraryEntry entry) {
    final story = entry.story;
    final accent = story.isComic ? AppColors.comics : AppColors.novels;
    final onAccent = story.isComic ? AppColors.pureWhite : Colors.black;
    final typeLabel = story.isComic ? 'Comic' : 'Novel';
    final unit = story.isComic ? 'Episodes' : 'Chapters';
    final filter = _filter;

    return InkWell(
      onTap: () {
        if (_selecting) {
          _toggleSelect(entry);
        } else {
          _openDetails(entry);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Checkbox (delete mode only)
            if (_selecting) ...[
              Checkbox(
                value: _selected.contains(entry),
                activeColor: AppColors.primary,
                onChanged: (_) => _toggleSelect(entry),
              ),
              const SizedBox(width: 4),
            ],

            // Cover (all sections)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                story.coverPath,
                width: 96,
                height: 128,
                fit: BoxFit.cover,
                cacheWidth: 240,
              ),
            ),
            const SizedBox(width: 14),

            // Details (all sections)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _pill(typeLabel, accent, onAccent),
                  const SizedBox(height: 6),
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyText.copyWith(
                      fontSize: 16,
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
                  const SizedBox(height: 4),
                  Text(
                    '$typeLabel · ${entry.totalChapters} $unit',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),

                  // Reading: where to start and progress
                  if (filter == LibraryFilter.reading) ...[
                    const SizedBox(height: 10),
                    Text(
                      _startText(entry),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: entry.progress,
                        minHeight: 3,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],

                  // Downloads: downloaded symbol and saved count only
                  if (filter == LibraryFilter.downloads) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.download_done_rounded,
                          size: 16,
                          color: AppColors.pureWhite,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Downloaded · ${entry.downloadedChapters.length} saved',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Completed: completed label only
                  if (filter == LibraryFilter.completed) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Completed',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Reading: play button (hidden in delete mode)
            if (!_selecting && filter == LibraryFilter.reading) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _openReader(entry),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: AppColors.pureWhite,
                    size: 22,
                  ),
                ),
              ),
            ],

            // Bookmarks: tappable bookmark button (hidden in delete mode)
            if (!_selecting && filter == LibraryFilter.bookmarks) ...[
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  entry.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 22,
                  color: AppColors.pureWhite,
                ),
                tooltip: entry.isBookmarked ? 'Remove bookmark' : 'Bookmark',
                onPressed: () => _toggleBookmark(entry),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ---------- Navigation ----------

  void _openDetails(LibraryEntry entry) {
    final inDownloads = _filter == LibraryFilter.downloads;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryDetailsScreen(
          story: entry.story,
          downloadedOnly: inDownloads,
          downloadedChapters: entry.downloadedChapters,
        ),
      ),
    );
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

  // ---------- Helpers ----------

  String _startText(LibraryEntry entry) {
    final unit = entry.story.isComic ? 'Episode' : 'Chapter';

    if (entry.isCompleted) return 'Completed';
    if (entry.currentChapter == 0) return 'Start · $unit 1';
    return 'Continue · $unit ${entry.currentChapter} / ${entry.totalChapters}';
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Center(
        child: Text(
          _selecting
              ? 'Nothing to select here'
              : 'Nothing in ${_filter.label} yet',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      ),
    );
  }
}
