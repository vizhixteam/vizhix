import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/notification_repository.dart';
import '../data/story_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'story_details_screen.dart';
import '../models/episode.dart';
import '../models/story_model.dart';
import '../widgets/app_image.dart';

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  return '${d.inDays}d';
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await notificationsRepository.load();
    await notificationsRepository.markAllRead();
  }

  void _open(AppNotification n) {
    final id = n.seriesId;
    final story = id == null ? null : storyRepository.byId(id);
    if (story == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StoryDetailsScreen(story: story)),
    );
  }

  Widget _leading(AppNotification n) {
    switch (n.type) {
      case 'streak_reminder':
        return _iconBadge(
          SvgPicture.asset('assets/icons/streak.svg', width: 22, height: 22),
        );
      case 'gift_received':
        return _iconBadge(
          SvgPicture.asset('assets/icons/gift.svg', width: 22, height: 22),
        );
      case 'comment_reply':
        return _iconBadge(
          Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary),
        );
      case 'comment_like':
        return _iconBadge(
          Icon(Icons.favorite_border_rounded, color: AppColors.primary),
        );
    }

    // new_episode: show the series cover
    final story = n.seriesId == null ? null : storyRepository.byId(n.seriesId!);
    if (story == null) {
      return _iconBadge(
        Icon(Icons.notifications_none_rounded, color: AppColors.primary),
      );
    }

    final number = (n.data['number'] as num?)?.toInt();
    final episode = number == null ? null : _findEpisode(story, number);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AppImage(
        path: episode?.thumbnailPath ?? story.coverPath,
        width: 44,
        height: 60,
        cacheWidth: 120,
        compact: true,
      ),
    );
  }

  Episode? _findEpisode(Story story, int number) {
    for (final list in story.episodesByLanguage.values) {
      for (final e in list) {
        if (e.number == number) return e;
      }
    }
    return null;
  }

  Widget _iconBadge(Widget child) {
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary.withValues(alpha: 0.2),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications', style: AppTextStyles.screenTitle),
      ),
      body: ListenableBuilder(
        listenable: notificationsRepository,
        builder: (context, _) {
          final items = notificationsRepository.items;

          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: notificationsRepository.load,
              child: ListView(
                children: [
                  SizedBox(
                    height: 300,
                    child: Center(
                      child: Text(
                        notificationsRepository.loading
                            ? 'Loading...'
                            : 'No notifications yet',
                        style: TextStyle(color: AppColors.secondaryText),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: notificationsRepository.load,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: Colors.white.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  onTap: () => _open(item),
                  leading: _leading(item),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    item.body,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  trailing: Text(
                    _ago(item.createdAt),
                    style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
