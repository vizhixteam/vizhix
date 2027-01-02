import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/public_profile_service.dart';
import '../theme/app_colors.dart';
import '../widgets/creator_verified_tick.dart';
import '../widgets/follow_button.dart';
import '../data/follow_repository.dart';
import '../utils/snack.dart';
import '../data/story_repository.dart';
import 'story_details_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  final String creatorId;
  const PublicProfileScreen({super.key, required this.creatorId});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final _service = PublicProfileService();
  late final Future<PublicProfile?> _profile;
  late final Future<List<PublicSeries>> _series;
  late final Future<List<CreatorLink>> _links;

  @override
  void initState() {
    super.initState();
    _profile = _service.loadProfile(widget.creatorId);
    _series = _service.loadSeries(widget.creatorId);
    _links = _service.loadLinks(widget.creatorId);
    followRepository.refreshCount(widget.creatorId);
  }

  /// Author, Artist, or Creator for both and official accounts.
  String _roleTitle(String? role) {
    switch (role) {
      case 'author':
        return 'Author';
      case 'artist':
        return 'Artist';
      default:
        return 'Creator';
    }
  }

  void _showLinks() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: FutureBuilder<List<CreatorLink>>(
          future: _links,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final links = snap.data ?? const <CreatorLink>[];
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Links',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                if (links.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Text(
                      'No links yet',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                for (final link in links)
                  ListTile(
                    leading: const Icon(Icons.link_rounded),
                    title: Text(link.label),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => _openLink(link.url),
                  ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openLink(String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) showAppSnack(context, 'Could not open this link');
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1).replaceAll('.0', '')}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1).replaceAll('.0', '')}K';
    }
    return count.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0, // closer to the back button
        title: FutureBuilder<PublicProfile?>(
          future: _profile,
          builder: (context, snap) => Text(
            _roleTitle(snap.data?.badgeRole),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        actions: [
          FutureBuilder<List<CreatorLink>>(
            future: _links,
            builder: (context, snap) {
              final hasLinks = (snap.data ?? const <CreatorLink>[]).isNotEmpty;
              return IconButton(
                tooltip: 'Links',
                onPressed: _showLinks,
                icon: Icon(
                  Icons.link_rounded,
                  color: hasLinks
                      ? AppColors
                            .primary // purple when links exist
                      : AppColors.mutedText, // grey when none
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<PublicProfile?>(
        future: _profile,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final profile = snap.data;
          if (profile == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_off_outlined,
                    size: 36,
                    color: AppColors.mutedText,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'This profile is not available.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            );
          }

          return FutureBuilder<List<PublicSeries>>(
            future: _series,
            builder: (context, seriesSnap) {
              final seriesLoading =
                  seriesSnap.connectionState != ConnectionState.done;
              final seriesList = seriesSnap.data ?? const <PublicSeries>[];

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                children: [
                  _profileHeader(profile, seriesList.length),
                  const SizedBox(height: 24),
                  _seriesSection(
                    isLoading: seriesLoading,
                    list: seriesList,
                    isVerifiedCreator: profile.isVerified,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // ---------- Profile Header ----------

  Widget _avatar(String? avatarUrl) {
    final hasImage = avatarUrl != null && avatarUrl.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.3)],
        ),
      ),
      child: CircleAvatar(
        radius: 38,
        backgroundColor: AppColors.elevatedSurface,
        backgroundImage: hasImage ? NetworkImage(avatarUrl) : null,
        child: !hasImage
            ? Icon(
                Icons.person_rounded,
                size: 36,
                color: AppColors.secondaryText,
              )
            : null,
      ),
    );
  }

  Widget _profileHeader(PublicProfile p, int seriesCount) {
    final name = (p.displayName?.isNotEmpty ?? false)
        ? p.displayName!
        : (p.username ?? 'Creator');
    final isNotMe =
        Supabase.instance.client.auth.currentUser?.id != p.creatorId;
    final hasBio = p.bio?.trim().isNotEmpty ?? false;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Avatar + Name/Handle + Stats
          Row(
            children: [
              _avatar(p.avatarUrl),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        CreatorVerifiedTick(creatorId: p.creatorId, size: 18),
                      ],
                    ),
                    if (p.username != null && p.username!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '@${p.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                    if (p.isVerified) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ListenableBuilder(
                            listenable: followRepository,
                            builder: (context, _) {
                              final count = followRepository.followersFor(
                                p.creatorId,
                                fallback: p.followers,
                              );
                              return _inlineStat(
                                value: _formatCount(count),
                                label: count == 1 ? 'Follower' : 'Followers',
                              );
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '•',
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          _inlineStat(value: '$seriesCount', label: 'Series'),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Bio
          if (hasBio) ...[
            const SizedBox(height: 14),
            Text(
              p.bio!.trim(),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.secondaryText,
              ),
            ),
          ],

          // Follow CTA (only for creators & when viewing someone else)
          if (p.isVerified && isNotMe) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FollowButton(creatorId: p.creatorId),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inlineStat({required String value, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  // ---------- Series Section ----------

  Widget _seriesSection({
    required bool isLoading,
    required List<PublicSeries> list,
    required bool isVerifiedCreator,
  }) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (list.isEmpty) {
      if (!isVerifiedCreator) return const SizedBox.shrink();
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.auto_stories_outlined,
              size: 28,
              color: AppColors.mutedText,
            ),
            const SizedBox(height: 8),
            Text(
              'No published series yet',
              style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 14),
          child: Row(
            children: [
              const Text(
                'Published Series',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Text(
                  '${list.length}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 10,
            childAspectRatio: 0.58,
          ),
          itemBuilder: (context, index) => _seriesGridCard(list[index]),
        ),
      ],
    );
  }

  Widget _seriesGridCard(PublicSeries s) {
    final isUrl = s.coverPath.startsWith('http');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSeries(s.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: isUrl
                      ? Image.network(
                          s.coverPath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _coverPlaceholder(),
                        )
                      : _coverPlaceholder(),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      s.isComic ? 'COMIC' : 'NOVEL',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _openSeries(String seriesId) {
    final story = storyRepository.byId(seriesId);
    if (story == null) {
      showAppSnack(context, 'This series is not available right now');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      color: AppColors.elevatedSurface,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 24,
          color: AppColors.mutedText,
        ),
      ),
    );
  }
}
