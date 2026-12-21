import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/story_model.dart';

/// Remembers which language each series was last read in.
class LanguageRepository extends ChangeNotifier {
  final Map<String, String> _chosen = {};

  /// The chosen language for a series, or the first available one.
  String selectedFor(Story story) => _chosen[story.id] ?? story.languages.first;

  Future<void> load(List<Story> stories) async {
    final prefs = await SharedPreferences.getInstance();
    for (final s in stories) {
      final saved = prefs.getString('lang_${s.id}');
      if (saved != null && s.languages.contains(saved)) {
        _chosen[s.id] = saved;
      }
    }
    notifyListeners();
  }

  Future<void> choose(Story story, String language) async {
    _chosen[story.id] = language;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang_${story.id}', language);
  }
}

final languageRepository = LanguageRepository();
