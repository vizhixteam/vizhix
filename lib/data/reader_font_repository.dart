import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_text_styles.dart';

class ReaderFontRepository extends ChangeNotifier {
  final Map<String, String> _chosen = {}; // language -> font family

  /// The font family to use for a language. Falls back to the default
  /// (the last option, which is the serif) if nothing was saved.
  String familyFor(String language) {
    final options = AppTextStyles.readerFontsFor(language);
    final saved = _chosen[language];
    if (saved != null && options.any((f) => f.family == saved)) return saved;
    return options.last.family;
  }

  /// Call once at app start with every language in the library.
  Future<void> load(Iterable<String> languages) async {
    final prefs = await SharedPreferences.getInstance();
    for (final lang in languages) {
      final saved = prefs.getString('reader_font_$lang');
      if (saved != null) _chosen[lang] = saved;
    }
    notifyListeners();
  }

  Future<void> choose(String language, String family) async {
    _chosen[language] = family;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reader_font_$language', family);
  }
}

final readerFontRepository = ReaderFontRepository();
