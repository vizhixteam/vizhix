import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/library_entry.dart';
import 'story_repository.dart';

// One shared instance for Library, Home, and the reader.
final libraryRepository = LibraryRepository();

class LibraryRepository extends ChangeNotifier {
  Database? _db;
  List<LibraryEntry> _entries = [];

  List<LibraryEntry> get entries => _entries;

  Future<Database> _database() async {
    if (_db != null) return _db!;

    final path = join(await getDatabasesPath(), 'novics_library.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE library_entries (
            series_id TEXT PRIMARY KEY,
            current_chapter INTEGER NOT NULL DEFAULT 0,
            finished_chapters INTEGER NOT NULL DEFAULT 0,
            total_chapters INTEGER NOT NULL DEFAULT 0,
            resume_percent REAL NOT NULL DEFAULT 0,
            last_read_at INTEGER,
            bookmarked_at INTEGER,
            completed_at INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE downloaded_chapters (
            series_id TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            downloaded_at INTEGER NOT NULL,
            PRIMARY KEY (series_id, chapter)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE library_entries ADD COLUMN resume_percent REAL NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return _db!;
  }

  // Bookmarked series id -> when it was bookmarked. From the server.
  final Map<String, DateTime> _bookmarked = {};
  bool _watchingAuth = false;

  bool isBookmarked(String id) => _bookmarked.containsKey(id);

  /// Loads bookmarks from the server. Call at startup. Reloads on sign-in
  /// and clears on sign-out.
  Future<void> loadBookmarks() async {
    if (!_watchingAuth) {
      _watchingAuth = true;
      Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.session == null) {
          _bookmarked.clear();
          _reload();
        } else {
          loadBookmarks();
        }
      });
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await Supabase.instance.client
          .from('bookmarks')
          .select('series_id, created_at')
          .eq('user_id', user.id)
          .timeout(const Duration(seconds: 10));
      _bookmarked
        ..clear()
        ..addEntries(
          rows.map(
            (r) => MapEntry(
              r['series_id'] as String,
              DateTime.parse(r['created_at'] as String).toLocal(),
            ),
          ),
        );
      await _reload();
    } catch (e) {
      debugPrint('Bookmarks load failed: $e');
    }
  }

  LibraryEntry? entryFor(String id) {
    for (final e in _entries) {
      if (e.story.id == id) return e;
    }
    return null;
  }

  bool isChapterDownloaded(String id, int chapter) => _entries.any(
    (e) => e.story.id == id && e.downloadedChapters.contains(chapter),
  );

  /// Works even if the series has no library row yet.
  /// Adds or removes a bookmark. Changes on screen at once, then saves.
  /// Returns true if now bookmarked, false if not. Puts the old state back
  /// if the save fails.
  Future<bool> toggleBookmarkById(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    final oldTime = _bookmarked[id];
    final nowOn = oldTime == null;

    _setLocalBookmark(id, nowOn ? DateTime.now() : null);

    if (user == null) {
      _setLocalBookmark(id, oldTime);
      return !nowOn;
    }

    try {
      final client = Supabase.instance.client;
      if (nowOn) {
        await client.from('bookmarks').upsert({
          'user_id': user.id,
          'series_id': id,
        }, ignoreDuplicates: true);
      } else {
        await client
            .from('bookmarks')
            .delete()
            .eq('user_id', user.id)
            .eq('series_id', id);
      }
      return nowOn;
    } catch (e) {
      debugPrint('Bookmark save failed: $e');
      _setLocalBookmark(id, oldTime);
      return !nowOn;
    }
  }

  void _setLocalBookmark(String id, DateTime? at) {
    if (at == null) {
      _bookmarked.remove(id);
    } else {
      _bookmarked[id] = at;
    }
    _reload();
  }

  Future<void> toggleBookmark(LibraryEntry entry) async {
    await toggleBookmarkById(entry.story.id);
  }

  /// Call once at app start, before runApp.
  Future<void> load() async {
    final db = await _database();
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM library_entries'),
        ) ??
        0;
    if (count == 0) await _seedSampleData(db);
    await _reload();
  }

  // ---------- Reads ----------

  Future<void> _reload() async {
    final db = await _database();
    final rows = await db.query('library_entries');
    final downloadRows = await db.query('downloaded_chapters');

    final downloads = <String, Set<int>>{};
    final latestDownload = <String, DateTime>{};
    for (final row in downloadRows) {
      final id = row['series_id'] as String;
      final at = _date(row['downloaded_at'])!;
      downloads.putIfAbsent(id, () => <int>{}).add(row['chapter'] as int);
      final current = latestDownload[id];
      if (current == null || at.isAfter(current)) latestDownload[id] = at;
    }

    final storyById = {for (final s in storyRepository.all()) s.id: s};

    final result = <LibraryEntry>[];
    final seen = <String>{};
    for (final row in rows) {
      final id = row['series_id'] as String;
      final story = storyById[id];
      if (story == null) continue;
      seen.add(id);

      result.add(
        LibraryEntry(
          story: story,
          currentChapter: row['current_chapter'] as int,
          finishedChapters: row['finished_chapters'] as int,
          totalChapters: row['total_chapters'] as int,
          isBookmarked: _bookmarked.containsKey(id),
          resumePercent: (row['resume_percent'] as num).toDouble(),
          bookmarkedAt: _bookmarked[id],
          downloadedChapters: downloads[id] ?? const {},
          downloadedAt: latestDownload[id],
          lastReadAt: _date(row['last_read_at']),
          completedAt: _date(row['completed_at']),
        ),
      );
    }

    // Bookmarked series that have no local row yet
    for (final entry in _bookmarked.entries) {
      if (seen.contains(entry.key)) continue;
      final story = storyById[entry.key];
      if (story == null) continue;

      result.add(
        LibraryEntry(
          story: story,
          currentChapter: 0,
          finishedChapters: 0,
          totalChapters: story.totalChapters,
          isBookmarked: true,
          bookmarkedAt: entry.value,
          downloadedChapters: downloads[entry.key] ?? const {},
          downloadedAt: latestDownload[entry.key],
        ),
      );
    }

    _entries = result;
    notifyListeners();
  }

  DateTime? _date(Object? millis) => millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millis as int);

  /// Removes only the data behind one Library section, keeping the rest.
  Future<void> removeFromSection(LibraryFilter filter, Set<String> ids) async {
    if (ids.isEmpty) return;

    if (filter == LibraryFilter.bookmarks) {
      final user = Supabase.instance.client.auth.currentUser;
      for (final id in ids) {
        _bookmarked.remove(id);
      }
      await _reload();
      if (user != null) {
        try {
          await Supabase.instance.client
              .from('bookmarks')
              .delete()
              .eq('user_id', user.id)
              .inFilter('series_id', ids.toList());
        } catch (e) {
          debugPrint('Bookmark removal failed: $e');
          await loadBookmarks(); // show what the server still has
        }
      }
      return;
    }

    final db = await _database();
    final batch = db.batch();

    for (final id in ids) {
      switch (filter) {
        case LibraryFilter.reading:
          batch.update(
            'library_entries',
            {
              'current_chapter': 0,
              'finished_chapters': 0,
              'last_read_at': null,
            },
            where: 'series_id = ?',
            whereArgs: [id],
          );
        case LibraryFilter.downloads:
          batch.delete(
            'downloaded_chapters',
            where: 'series_id = ?',
            whereArgs: [id],
          );
        case LibraryFilter.completed:
          batch.update(
            'library_entries',
            {
              'completed_at': null,
              'current_chapter': 0,
              'finished_chapters': 0,
            },
            where: 'series_id = ?',
            whereArgs: [id],
          );
        case LibraryFilter.bookmarks:
        case LibraryFilter.subscribed:
        case LibraryFilter.unlocked:
          break; // handled elsewhere
      }
    }

    await batch.commit(noResult: true);
    await _removeEmptyEntries(db);
    await _reload();
  }

  /// Deletes library rows that hold no progress, bookmark, completion, or download.
  Future<void> _removeEmptyEntries(Database db) async {
    await db.execute('''
      DELETE FROM library_entries
      WHERE bookmarked_at IS NULL
        AND completed_at IS NULL
        AND current_chapter = 0
        AND series_id NOT IN (SELECT DISTINCT series_id FROM downloaded_chapters)
    ''');
  }

  Future<void> _lock = Future.value();

  /// Runs writes one after another, so two saves can't overwrite each other.
  Future<T> _serial<T>(Future<T> Function() action) {
    final run = _lock.then((_) => action());
    _lock = run.then((_) {}, onError: (_) {});
    return run;
  }

  /// Saves where the reader is. Never moves backwards: opening an earlier
  /// chapter keeps the furthest chapter reached and its saved place.
  Future<void> saveReadingPosition(
    String id,
    int chapter,
    int totalChapters, {
    double? percent, // 0 to 1, position inside the chapter
  }) {
    return _serial(() async {
      final db = await _database();
      await _ensureEntry(db, id);

      final rows = await db.query(
        'library_entries',
        where: 'series_id = ?',
        whereArgs: [id],
      );
      final row = rows.first;

      final saved = row['current_chapter'] as int;
      if (chapter < saved) return;

      final savedPercent = (row['resume_percent'] as num).toDouble();
      final newPercent = percent ?? (chapter == saved ? savedPercent : 0.0);

      await db.update(
        'library_entries',
        {
          'current_chapter': chapter,
          'total_chapters': totalChapters,
          'resume_percent': newPercent.clamp(0.0, 1.0),
          'last_read_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'series_id = ?',
        whereArgs: [id],
      );
      await _reload();
    });
  }

  /// Called by the reader when a chapter reaches 90%.
  Future<void> markChapterFinished(String id, int chapter) async {
    final db = await _database();
    await _ensureEntry(db, id);

    final row = (await db.query(
      'library_entries',
      where: 'series_id = ?',
      whereArgs: [id],
    )).first;

    final total = row['total_chapters'] as int;
    final finished = row['finished_chapters'] as int;
    final newFinished = chapter > finished ? chapter : finished;
    final justCompleted =
        total > 0 && newFinished >= total && row['completed_at'] == null;

    await db.update(
      'library_entries',
      {
        'finished_chapters': newFinished,
        if (justCompleted)
          'completed_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'series_id = ?',
      whereArgs: [id],
    );
    await _reload();
  }

  /// Called when a chapter finishes saving to the device.
  Future<void> saveDownloadedChapter(String id, int chapter) async {
    final db = await _database();
    await _ensureEntry(db, id);
    await db.insert('downloaded_chapters', {
      'series_id': id,
      'chapter': chapter,
      'downloaded_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _reload();
  }

  Future<void> _ensureEntry(Database db, String id) {
    return db.insert('library_entries', {
      'series_id': id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // ---------- Seed data (first run only) ----------

  Future<void> _seedSampleData(Database db) async {
    final now = DateTime.now();
    const samples = [
      (
        current: 4,
        finished: 3,
        total: 12,
        bookmarked: true,
        downloads: [1, 2, 3],
      ),
      (
        current: 12,
        finished: 12,
        total: 12,
        bookmarked: false,
        downloads: [10, 11, 12],
      ),
      (current: 0, finished: 0, total: 8, bookmarked: true, downloads: [1, 2]),
      (
        current: 3,
        finished: 2,
        total: 10,
        bookmarked: false,
        downloads: [1, 2, 3, 4],
      ),
      (
        current: 20,
        finished: 20,
        total: 20,
        bookmarked: false,
        downloads: <int>[],
      ),
    ];

    final stories = storyRepository.all();
    final batch = db.batch();

    for (var i = 0; i < stories.length; i++) {
      final s = samples[i % samples.length];
      final id = stories[i].id;

      batch.insert('library_entries', {
        'series_id': id,
        'current_chapter': s.current,
        'finished_chapters': s.finished,
        'total_chapters': s.total,
        'last_read_at': now
            .subtract(Duration(hours: i * 5))
            .millisecondsSinceEpoch,
        'bookmarked_at': s.bookmarked
            ? now.subtract(Duration(days: i * 2)).millisecondsSinceEpoch
            : null,
        'completed_at': s.current >= s.total
            ? now.subtract(Duration(days: i)).millisecondsSinceEpoch
            : null,
      });

      for (final chapter in s.downloads) {
        batch.insert('downloaded_chapters', {
          'series_id': id,
          'chapter': chapter,
          'downloaded_at': now
              .subtract(Duration(days: i * 3))
              .millisecondsSinceEpoch,
        });
      }
    }

    await batch.commit(noResult: true);
  }
}
