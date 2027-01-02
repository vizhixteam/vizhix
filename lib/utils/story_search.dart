import '../models/story_model.dart';

/// True when the query matches a series' title, genres, subgenres,
/// languages or synopsis, in any language. Case-insensitive.
bool storyMatches(Story s, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;

  bool has(String? text) => text != null && text.toLowerCase().contains(q);

  return has(s.title) ||
      s.secondaryTitles.values.any(has) ||
      s.genre.any(has) ||
      s.subgenre.any(has) ||
      s.languages.any(has) ||
      has(s.synopsis) ||
      s.secondarySynopses.values.any(has);
}
