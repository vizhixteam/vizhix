import 'package:flutter/material.dart';

import '../data/download_queue.dart';
import '../data/language_progress_repository.dart';
import '../data/library_repository.dart';
import '../data/story_repository.dart';
import '../data/subscription_repository.dart';
import '../data/unlock_repository.dart';
import '../models/library_entry.dart';
import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/count_format.dart';
import '../widgets/app_image.dart';
import 'story_details_screen.dart';
import 'story_reader_screen.dart';
import '../widgets/read_button.dart';

enum _SortMode {
  recent('Latest first'),
  title('Title A to Z');

  final String label;
  const _SortMode(this.label);
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  LibraryFilter _filter = LibraryFilter.reading;
  _SortMode _sortMode = _SortMode.recent;

  // Search within the current pill
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';

  // Delete mode (stores series ids, which survive reloads)
  bool _selecting = false;
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    libraryRepository.addListener(_onLibraryChanged);
    subscriptionRepository.addListener(_onLibraryChanged);
    unlockRepository.addListener(_onLibraryChanged);
    languageProgressRepository.addListener(_onLibraryChanged);
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    libraryRepository.removeListener(_onLibraryChanged);
    subscriptionRepository.removeListener(_onLibraryChanged);
    unlockRepository.removeListener(_onLibraryChanged);
    languageProgressRepository.removeListener(_onLibraryChanged);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onLibraryChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final source = switch (_filter) {
      LibraryFilter.subscribed => _entriesFor(
        subscriptionRepository.subscribedIds,
      ),
      LibraryFilter.unlocked => _entriesFor(unlockRepository.unlockedStoryIds),
      LibraryFilter.reading => _readingEntries(),
      LibraryFilter.completed => _completedEntries(),
      _ => libraryRepository.entries.where((e) => e.matches(_filter)).toList(),
    };

    final filtered = _query.isEmpty
        ? source
        : source
              .where(
                (e) =>
                    e.story.title.toLowerCase().contains(_query.toLowerCase()),
              )
              .toList();
    final visible = _sortFor(_filter, filtered);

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
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView.separated(
          // Always scrollable, so pull to refresh works on short lists too
          physics: const AlwaysScrollableScrollPhysics(),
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
            // First item: filter pills and search, so they scroll with the list
            if (index == 0) {
              return Column(children: [_buildFilterRow(), _buildSearchField()]);
            }

            if (visible.isEmpty) return _buildEmptyState();

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildEntryCard(visible[index - 1]),
            );
          },
        ),
      ),
    );
  }

  // ---------- Filter, sort, search ----------

  void _setFilter(LibraryFilter filter) {
    setState(() {
      _filter = filter;
      _selected.clear();
      _selecting = false;
      _query = '';
      _searchController.clear();
    });
  }

  Widget _buildSearchField() {
    final focused = _searchFocus.hasFocus;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 12, right: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: focused ? 0.5 : 0.15),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: 18,
              color: focused ? AppColors.primaryText : AppColors.mutedText,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                onChanged: (v) => setState(() => _query = v.trim()),
                style: TextStyle(fontSize: 13, color: AppColors.primaryText),
                decoration: InputDecoration(
                  hintText: 'Search ${_filter.label}',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.mutedText,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (_query.isNotEmpty)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.secondaryText,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
          ],
        ),
      ),
    );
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
      LibraryFilter.reading => languageProgressRepository.lastReadAt(
        entry.story.id,
      ),
      LibraryFilter.bookmarks => entry.bookmarkedAt,
      LibraryFilter.downloads => entry.downloadedAt,
      LibraryFilter.completed => languageProgressRepository.lastReadAt(
        entry.story.id,
      ),
      LibraryFilter.subscribed => null,
      LibraryFilter.unlocked => null,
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

  // ---------- Data lookups ----------

  /// Builds Library rows for stories that have no reading record yet.
  List<LibraryEntry> _entriesFor(Iterable<String> storyIds) {
    final result = <LibraryEntry>[];
    for (final id in storyIds) {
      final story = _findStory(id);
      if (story == null) continue;
      result.add(
        libraryRepository.entryFor(id) ??
            LibraryEntry(
              story: story,
              currentChapter: 0,
              finishedChapters: 0,
              totalChapters: story.totalChapters,
              isBookmarked: false,
            ),
      );
    }
    return result;
  }

  Story? _findStory(String id) => storyRepository.byId(id);

  List<LibraryEntry> _entriesForStories(Iterable<Story> stories) => [
    for (final story in stories)
      libraryRepository.entryFor(story.id) ??
          LibraryEntry(
            story: story,
            currentChapter: 0,
            finishedChapters: 0,
            totalChapters: story.totalChapters,
            isBookmarked: false,
          ),
  ];

  List<LibraryEntry> _readingEntries() => _entriesForStories(
    storyRepository.all().where(languageProgressRepository.isReading),
  );

  List<LibraryEntry> _completedEntries() => _entriesForStories(
    storyRepository.all().where(languageProgressRepository.isCompleted),
  );

  /// Reading row: the unfinished language and where the reader stopped.
  String _readingLine(Story story) {
    final lang = languageProgressRepository.unfinishedLanguage(story);
    if (lang == null) return '';
    final unit = story.isComic ? 'Episode' : 'Chapter';
    final p = languageProgressRepository.progressFor(story.id, lang);
    final last = p?.lastChapter ?? 0;
    return 'Continue · $lang · $unit $last / ${story.chaptersFor(lang)}';
  }

  /// Reading row progress: finished chapters in the unfinished language.
  double _readingProgress(Story story) {
    final lang = languageProgressRepository.unfinishedLanguage(story);
    if (lang == null) return 0;
    final total = story.chaptersFor(lang);
    final done =
        languageProgressRepository
            .progressFor(story.id, lang)
            ?.finishedChapters ??
        0;
    return total == 0 ? 0 : (done / total).clamp(0.0, 1.0);
  }

  /// Completed row: the languages the reader finished, kept short.
  String _completedLine(Story story) {
    final done = languageProgressRepository
        .startedLanguages(story.id)
        .where(
          (lang) => languageProgressRepository.isLanguageFinished(story, lang),
        )
        .toList();

    if (done.isEmpty) return 'Completed';
    if (done.length <= 2) return 'Completed in ${done.join(', ')}';
    return 'Completed in ${done.take(2).join(', ')} +${done.length - 2}';
  }

  /// Play button: the unfinished language, from the last chapter opened.
  void _openReader(LibraryEntry entry) {
    final story = entry.story;
    final lang =
        languageProgressRepository.unfinishedLanguage(story) ??
        story.defaultLanguage;
    final last =
        languageProgressRepository.progressFor(story.id, lang)?.lastChapter ??
        0;
    final chapter = last == 0 ? 1 : last;
    final percent = languageProgressRepository.percentFor(
      story.id,
      lang,
      chapter,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryReaderScreen(
          story: story,
          chapterNumber: chapter,
          isImageChapter: story.isImageChapter(chapter),
          startPercent: percent,
          language: lang,
        ),
      ),
    );
  }

  // ---------- Downloads sheet ----------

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

  Future<void> _refresh() async {
    // Later: reload the Library from the server here.
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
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
            child: AppImage(
              path: task.story.coverPath,
              width: 40,
              height: 56,
              cacheWidth: 120,
              compact: true,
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
      final id = entry.story.id;
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  Future<void> _confirmDelete() async {
    final count = _selected.length;
    final section = _filter;

    final what = switch (section) {
      LibraryFilter.reading => 'reading progress',
      LibraryFilter.bookmarks => 'bookmarks',
      LibraryFilter.downloads => 'downloaded chapters',
      LibraryFilter.completed => 'completed status',
      LibraryFilter.subscribed => 'subscriptions',
      LibraryFilter.unlocked => 'unlocked episodes',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove $count from ${section.label}?'),
        content: Text(
          'This removes $what for the selected series. '
          'Its data in other sections stays in place.',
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

    switch (section) {
      case LibraryFilter.unlocked:
        for (final id in _selected) {
          unlockRepository.clearStory(id);
        }
      case LibraryFilter.subscribed:
        for (final id in _selected) {
          if (subscriptionRepository.isSubscribed(id)) {
            subscriptionRepository.toggle(id);
          }
        }
      default:
        await libraryRepository.removeFromSection(section, {..._selected});
    }

    if (!mounted) return;
    setState(() {
      _selected.clear();
      _selecting = false;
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

  /// The language the reader opened most recently for this series.
  String? _lastReadLanguage(Story story) {
    String? best;
    DateTime? bestAt;
    for (final lang in languageProgressRepository.startedLanguages(story.id)) {
      final at = languageProgressRepository
          .progressFor(story.id, lang)
          ?.lastReadAt;
      if (at != null && (bestAt == null || at.isAfter(bestAt))) {
        best = lang;
        bestAt = at;
      }
    }
    return best;
  }

  /// The title on a Library card. Reading uses the language still in
  /// progress, so it matches the Continue line. Other filters use the
  /// language read most recently.
  String _cardTitle(LibraryEntry entry) {
    final story = entry.story;
    final lang = _filter == LibraryFilter.reading
        ? languageProgressRepository.unfinishedLanguage(story)
        : _lastReadLanguage(story);
    return story.titleFor(lang ?? story.defaultLanguage);
  }

  Widget _buildEntryCard(LibraryEntry entry) {
    final story = entry.story;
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
                value: _selected.contains(story.id),
                activeColor: AppColors.primary,
                onChanged: (_) => _toggleSelect(entry),
              ),
              const SizedBox(width: 4),
            ],

            // Cover (all sections)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AppImage(
                path: story.coverPath,
                width: 96,
                height: 128,
                cacheWidth: 240,
                compact: true,
              ),
            ),
            const SizedBox(width: 14),

            // Details (all sections)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    _cardTitle(entry),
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
                      _readingLine(story),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _readingProgress(story),
                        minHeight: 3,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],

                  // Unlocked: how many episodes the reader has unlocked
                  if (filter == LibraryFilter.unlocked) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_open_rounded,
                          size: 16,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${formatCount(unlockRepository.unlockedEpisodes(story.id).length)} unlocked',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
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

                  // Completed: the languages the reader finished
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
                        Expanded(
                          child: Text(
                            _completedLine(story),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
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
              ReadButton(onTap: () => _openReader(entry)),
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
                onPressed: () => libraryRepository.toggleBookmark(entry),
              ),
            ],
          ],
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

  // ---------- Helpers ----------

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Center(
        child: Text(
          _selecting
              ? 'Nothing to select here'
              : _query.isNotEmpty
              ? 'No matches for "$_query"'
              : 'Nothing in ${_filter.label} yet',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      ),
    );
  }
}
