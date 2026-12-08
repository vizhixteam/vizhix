import 'package:flutter/material.dart';

import '../models/story_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _libraryTabs = ['Series', 'Bookmarks', 'Subscribed'];
  String _selectedLibraryTab = 'Series';

  // Sample profile data. Replace with your user model later.
  static const _username = 'Arjun.K';
  static const _bio = 'Writer of slow-burn fantasy and quiet comics. Always reading the next chapter.';
  static const _links = {
    'Website': 'https://example.com',
    'Instagram': '@arjun.k',
  };

  @override
  Widget build(BuildContext context) {
    final items = _itemsFor(_selectedLibraryTab);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Post a novel or comic',
          onPressed: _openPostSheet,
        ),
        title: const Text('Profile', style: AppTextStyles.screenTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Menu',
            onPressed: _openMenu,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildHeader(),
          _buildLinks(),
          const SizedBox(height: 24),

          // Library heading
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Library',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          _buildLibraryTabs(),
          const SizedBox(height: 12),
          _buildLibraryGrid(items),
        ],
      ),
    );
  }

  // ---------- Header ----------

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.surface,
            backgroundImage: AssetImage('assets/profile/user.jpg'),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                _username,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 4),
              // Creator badge
              const Icon(
                Icons.verified_rounded,
                size: 18,
                color: Colors.purpleAccent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _bio,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinks() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: _links.entries
            .map(
              (e) => ActionChip(
                avatar: const Icon(Icons.link_rounded, size: 16),
                label: Text(e.key),
                onPressed: () {
                  // TODO: open e.value with url_launcher.
                },
              ),
            )
            .toList(),
      ),
    );
  }

  // ---------- Library ----------

  Widget _buildLibraryTabs() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _libraryTabs.length,
        itemBuilder: (context, index) {
          final tab = _libraryTabs[index];
          final selected = _selectedLibraryTab == tab;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(tab),
              selected: selected,
              onSelected: (_) => setState(() => _selectedLibraryTab = tab),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLibraryGrid(List<Story> items) {
    if (items.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'Nothing in $_selectedLibraryTab yet',
            style: TextStyle(color: AppColors.secondaryText),
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 108,
        mainAxisSpacing: 10.4,
        crossAxisSpacing: 12,
        mainAxisExtent: 215,
      ),
      itemBuilder: (context, index) {
        final story = items[index];
        return GestureDetector(
          onTap: () {
            // TODO: Navigator.push to StoryDetailsScreen(story: story)
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  height: 158,
                  color: AppColors.surface,
                  child: Image.asset(
                    story.coverPath,
                    fit: BoxFit.cover,
                    cacheWidth: 360,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                story.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                story.genre.join(' / '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              ),
            ],
          ),
        );
      },
    );
  }

  // Placeholder data per tab. Replace with real user lists.
  List<Story> _itemsFor(String tab) {
    switch (tab) {
      case 'Bookmarks':
        return dummyNovels.take(3).toList();
      case 'Subscribed':
        return dummyComics.take(4).toList();
      default:
        return [...dummyNovels.take(3), ...dummyComics.take(3)];
    }
  }

  // ---------- Actions (placeholders) ----------

  void _openPostSheet() {
    // TODO: open a sheet or screen to choose Novel or Comic and upload.
  }

  void _openMenu() {
    // TODO: open settings, logout, help, etc.
  }
}
