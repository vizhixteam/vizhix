import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/library_entry.dart';
import '../models/story_model.dart';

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
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE library_entries (
            series_id TEXT PRIMARY KEY,
            current_chapter INTEGER NOT NULL DEFAULT 0,
            finished_chapters INTEGER NOT NULL DEFAULT 0,
            total_chapters INTEGER NOT NULL DEFAULT 0,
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
    );
    return _db!;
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

    final storyById = {
      for (final s in [...dummyNovels, ...dummyComics]) s.id: s,
    };

    final result = <LibraryEntry>[];
    for (final row in rows) {
      final id = row['series_id'] as String;
      final story = storyById[id];
      if (story == null) continue;

      result.add(
        LibraryEntry(
          story: story,
          currentChapter: row['current_chapter'] as int,
          finishedChapters: row['finished_chapters'] as int,
          totalChapters: row['total_chapters'] as int,
          isBookmarked: row['bookmarked_at'] != null,
          bookmarkedAt: _date(row['bookmarked_at']),
          downloadedChapters: downloads[id] ?? const {},
          downloadedAt: latestDownload[id],
          lastReadAt: _date(row['last_read_at']),
          completedAt: _date(row['completed_at']),
        ),
      );
    }

    _entries = result;
    notifyListeners();
  }

  DateTime? _date(Object? millis) => millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millis as int);

  // ---------- Writes ----------

  Future<void> toggleBookmark(LibraryEntry entry) async {
    final db = await _database();
    final on = !entry.isBookmarked;
    await db.update(
      'library_entries',
      {'bookmarked_at': on ? DateTime.now().millisecondsSinceEpoch : null},
      where: 'series_id = ?',
      whereArgs: [entry.story.id],
    );
    await _reload();
  }

  Future<void> removeSeries(Set<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _database();
    final batch = db.batch();
    for (final id in ids) {
      batch.delete('library_entries', where: 'series_id = ?', whereArgs: [id]);
      batch.delete(
        'downloaded_chapters',
        where: 'series_id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
    await _reload();
  }

  /// Called by the reader when a chapter opens.
  Future<void> saveReadingPosition(
    String id,
    int chapter,
    int totalChapters,
  ) async {
    final db = await _database();
    await _ensureEntry(db, id);
    await db.update(
      'library_entries',
      {
        'current_chapter': chapter,
        'total_chapters': totalChapters,
        'last_read_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'series_id = ?',
      whereArgs: [id],
    );
    await _reload();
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
    await db.insert(
      'downloaded_chapters',
      {
        'series_id': id,
        'chapter': chapter,
        'downloaded_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _reload();
  }

  Future<void> _ensureEntry(Database db, String id) {
    return db.insert(
      'library_entries',
      {'series_id': id},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ---------- Seed data (first run only) ----------

  Future<void> _seedSampleData(Database db) async {
    final now = DateTime.now();
    const samples = [
      (current: 4, finished: 3, total: 12, bookmarked: true, downloads: [1, 2, 3]),
      (current: 12, finished: 12, total: 12, bookmarked: false, downloads: [10, 11, 12]),
      (current: 0, finished: 0, total: 8, bookmarked: true, downloads: [1, 2]),
      (current: 3, finished: 2, total: 10, bookmarked: false, downloads: [1, 2, 3, 4]),
      (current: 20, finished: 20, total: 20, bookmarked: false, downloads: <int>[]),
    ];

    final stories = [...dummyNovels, ...dummyComics];
    final batch = db.batch();

    for (var i = 0; i < stories.length; i++) {
      final s = samples[i % samples.length];
      final id = stories[i].id;

      batch.insert('library_entries', {
        'series_id': id,
        'current_chapter': s.current,
        'finished_chapters': s.finished,
        'total_chapters': s.total,
        'last_read_at':
            now.subtract(Duration(hours: i * 5)).millisecondsSinceEpoch,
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
          'downloaded_at':
              now.subtract(Duration(days: i * 3)).millisecondsSinceEpoch,
        });
      }
    }

    await batch.commit(noResult: true);
  }
}