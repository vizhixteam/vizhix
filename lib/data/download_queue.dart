import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/story_model.dart';
import '../data/library_repository.dart';

enum DownloadStatus { downloading, done, cancelled }

class DownloadTask {
  final Story story;
  final int chapter;
  double progress;
  DownloadStatus status;

  DownloadTask({
    required this.story,
    required this.chapter,
    this.progress = 0,
    this.status = DownloadStatus.downloading,
  });
}

final downloadQueue = DownloadQueue();

class DownloadQueue extends ChangeNotifier {
  final List<DownloadTask> tasks = [];
  final Map<DownloadTask, Timer> _timers = {};

  void add(Story story, int chapter) {
    final task = DownloadTask(story: story, chapter: chapter);
    tasks.add(task);
    _start(task);
    notifyListeners();
  }

  void _start(DownloadTask task) {
    task.status = DownloadStatus.downloading;
    _timers[task] = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      task.progress = (task.progress + 0.1).clamp(0.0, 1.0);

      if (task.progress >= 1) {
        timer.cancel();
        _timers.remove(task);
        task.status = DownloadStatus.done;
        libraryRepository.saveDownloadedChapter(task.story.id, task.chapter);
      }
      notifyListeners();
    });
  }

  void cancel(DownloadTask task) {
    _timers.remove(task)?.cancel();
    task.status = DownloadStatus.cancelled;
    notifyListeners();
  }

  void retry(DownloadTask task) {
    task.progress = 0;
    _start(task);
    notifyListeners();
  }

  void clearFinished() {
    tasks.removeWhere(
      (t) =>
          t.status == DownloadStatus.done ||
          t.status == DownloadStatus.cancelled,
    );
    notifyListeners();
  }

  bool isActive(String id, int chapter) => tasks.any(
    (t) =>
        t.story.id == id &&
        t.chapter == chapter &&
        t.status == DownloadStatus.downloading,
  );

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
  }
}
