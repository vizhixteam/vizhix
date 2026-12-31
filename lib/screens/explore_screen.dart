import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/story_list_tile.dart';
import 'story_details_screen.dart';
import 'story_list_screen.dart';
import '../utils/count_format.dart';
import '../data/story_repository.dart';

import 'dart:async';

/// Tile colors for genres, assigned in order.
const List<Color> _genrePalette = [
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFFF59E0B),
  Color(0xFF10B981),
  Color(0xFF3B82F6),
  Color(0xFFEF4444),
  Color(0xFF06B6D4),
  Color(0xFFF97316),
];

const String _recentKey = 'explore_recent_searches';
const int _maxRecent = 10;
const int _trendingCount = 10;

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

/// Public so the main screen can ask it to close an open search on back.
class ExploreScreenState extends State<ExploreScreen> {
  // 0 = All, 1 = Novels, 2 = Comics
  int _typeIndex = 0;
  static const List<String> _typeLabels = ['All', 'Novels', 'Comics'];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  bool _searchActive = false; // stays true until Cancel, not tied to focus
  Timer? _debounce;
  List<String> _recent = [];

  bool get _searching => _searchActive || _query.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) setState(() {}); // redraws the outline on focus change
    });
    _loadRecent();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Called by the main screen on back. Returns true if it closed a search.
  bool handleBack() {
    if (!_searching) return false;
    _cancelSearch();
    return true;
  }

  // ---------- Recent searches (saved on the phone) ----------

  Future<void> _loadRecent() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _recent = prefs.getStringList(_recentKey) ?? []);
  }

  Future<void> _saveRecent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recent);
  }

  void _submit(String raw) {
    _debounce?.cancel();
    final term = raw.trim();
    if (term.isEmpty) return;
    setState(() {
      _recent.removeWhere((t) => t.toLowerCase() == term.toLowerCase());
      _recent.insert(0, term);
      if (_recent.length > _maxRecent) {
        _recent = _recent.sublist(0, _maxRecent);
      }
      _query = term;
      _searchActive = true;
      _searchController.text = term;
    });
    _searchFocus.unfocus();
    _saveRecent();
  }

  void _removeRecent(String term) {
    setState(() => _recent.remove(term));
    _saveRecent();
  }

  void _clearRecent() {
    setState(() => _recent.clear());
    _saveRecent();
  }

  // ---------- Search state ----------

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  void _cancelSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _searchFocus.unfocus();
    setState(() {
      _query = '';
      _searchActive = false;
    });
  }

  // ---------- Data ----------

  List<Story> get _stories {
    final all = storyRepository.all();
    switch (_typeIndex) {
      case 1:
        return all.where((s) => !s.isComic).toList();
      case 2:
        return all.where((s) => s.isComic).toList();
      default:
        return all;
    }
  }

  /// Genres with how many stories each has, most common first.
  List<MapEntry<String, int>> get _genres {
    final counts = <String, int>{};
    for (final s in _stories) {
      for (final g in s.genre) {
        counts[g] = (counts[g] ?? 0) + 1;
      }
    }
    return counts.entries.toList()..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  }

  /// Stories in one genre, most read first.
  List<Story> _storiesIn(String genre) {
    final list = _stories.where((s) => s.genre.contains(genre)).toList();
    list.sort((a, b) => b.totalReads.compareTo(a.totalReads));
    return list;
  }

  /// Relevance first (title match, then other matches),
  /// then weekly searches, then weekly reads.
  List<Story> get _results {
    final q = _query.toLowerCase();
    final matches = _stories.where((s) {
      return s.title.toLowerCase().contains(q) ||
          s.secondaryTitles.values.any((t) => t.toLowerCase().contains(q)) ||
          s.genre.any((g) => g.toLowerCase().contains(q)) ||
          s.subgenre.any((g) => g.toLowerCase().contains(q)) ||
          s.creatorName.toLowerCase().contains(q);
    }).toList();

    int tier(Story s) => s.title.toLowerCase().contains(q) ? 0 : 1;

    matches.sort((a, b) {
      final byTier = tier(a).compareTo(tier(b));
      if (byTier != 0) return byTier;
      final bySearch = b.weeklySearches.compareTo(a.weeklySearches);
      if (bySearch != 0) return bySearch;
      return b.weeklyReads.compareTo(a.weeklyReads);
    });
    return matches;
  }

  /// True once any series has search counts. Search counts are not tracked yet.
  bool get _hasSearchData => _stories.any((s) => s.weeklySearches > 0);

  /// Section title for the trending list in the search panel.
  String get _trendingTitle =>
      _hasSearchData ? 'Trending searches' : 'Trending';

  /// Most searched this week when search data exists, otherwise by trend score.
  List<Story> get _trending {
    final list = [..._stories]
      ..sort((a, b) {
        if (_hasSearchData) {
          final bySearch = b.weeklySearches.compareTo(a.weeklySearches);
          if (bySearch != 0) return bySearch;
        }
        return b.trendScore.compareTo(a.trendScore);
      });
    return list.take(_trendingCount).toList();
  }

  // ---------- Navigation ----------

  void _openStory(Story s) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: s)),
    );
  }

  void _openGenre(String genre) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryListScreen(
          title: genre,
          stories: _storiesIn(genre),
          showType: _typeIndex == 0,
        ),
      ),
    );
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Explore', style: AppTextStyles.screenTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _searchField(),
          ),
          Expanded(child: _searching ? _searchPanel() : _browse()),
        ],
      ),
    );
  }

  Widget _searchField() {
    final focused = _searchFocus.hasFocus;

    return Row(
      children: [
        Expanded(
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
                    textInputAction: TextInputAction.search,
                    onTap: () => setState(() => _searchActive = true),
                    onChanged: (v) {
                      setState(() => _searchActive = true);
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 300), () {
                        if (mounted) setState(() => _query = v.trim());
                      });
                    },
                    onSubmitted: _submit,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search titles, tags or creators',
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
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.secondaryText,
                    ),
                    onPressed: _clearSearch,
                  ),
              ],
            ),
          ),
        ),
        if (_searching)
          TextButton(onPressed: _cancelSearch, child: const Text('Cancel')),
      ],
    );
  }

  /// Browse view: type switch and genre grid.
  Widget _browse() {
    final genres = _genres;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _typeSwitch(),
        ),
        _sectionHeader('Browse by genre'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: genres.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.9,
            ),
            itemBuilder: (context, i) =>
                _genreTile(genres[i].key, genres[i].value, i),
          ),
        ),
      ],
    );
  }

  /// Search view: results when typing, otherwise recent and trending.
  Widget _searchPanel() {
    if (_query.isNotEmpty) return _resultsList();

    final trending = _trending;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (_recent.isNotEmpty) ...[
          _sectionHeader(
            'Recent searches',
            top: 8,
            trailing: TextButton(
              onPressed: _clearRecent,
              child: const Text('Clear all'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final term in _recent) _recentChip(term)],
            ),
          ),
        ],
        _sectionHeader(_trendingTitle),
        for (final s in trending) ...[
          StoryListTile(
            story: s,
            showLanguages: true,
            showType: _typeIndex == 0,
            onTap: () => _openStory(s),
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ],
      ],
    );
  }

  Widget _resultsList() {
    final results = _results;

    if (results.isEmpty) {
      return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: AppColors.mutedText,
                ),
                const SizedBox(height: 12),
                Text(
                  'No results for "$_query"',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Try another title, genre or creator.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _sectionHeader('Others are searching'),
          for (final s in _trending) ...[
            StoryListTile(
              story: s,
              showLanguages: true,
              showType: _typeIndex == 0,
              onTap: () => _openStory(s),
            ),
            Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ],
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: 16,
        endIndent: 16,
        color: Colors.white.withValues(alpha: 0.06),
      ),
      itemBuilder: (context, i) => StoryListTile(
        story: results[i],
        showLanguages: true,
        showType: _typeIndex == 0,
        onTap: () => _openStory(results[i]),
      ),
    );
  }

  Widget _recentChip(String term) {
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => _submit(term),
            child: Text(
              term,
              style: TextStyle(fontSize: 13, color: AppColors.primaryText),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.close_rounded,
              size: 16,
              color: AppColors.secondaryText,
            ),
            onPressed: () => _removeRecent(term),
          ),
        ],
      ),
    );
  }

  /// Segmented switch: All | Novels | Comics.
  Widget _typeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _typeLabels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _typeIndex = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _typeIndex == i
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _typeLabels[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _typeIndex == i
                          ? AppColors.pureWhite
                          : AppColors.secondaryText,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing, double top = 20}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, top, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          trailing ?? const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _genreTile(String genre, int count, int index) {
    final color = _genrePalette[index % _genrePalette.length];

    return GestureDetector(
      onTap: () => _openGenre(genre),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, color.withValues(alpha: 0.35)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              genre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              '${formatCount(count)} titles',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
