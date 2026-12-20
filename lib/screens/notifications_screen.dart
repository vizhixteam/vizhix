import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  // Sample items for now. Later these come from the server.
  static const _items = [
    (
      title: 'Welcome to Novics',
      body: 'Start reading and subscribe to your favourite stories.',
      time: 'Now',
    ),
    (
      title: 'Tip',
      body:
          'Tap the bell on a story to get updates when new episodes come out.',
      time: 'Today',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications', style: AppTextStyles.screenTitle),
      ),
      body: _items.isEmpty
          ? Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _items.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: Colors.white.withValues(alpha: 0.06),
              ),
              itemBuilder: (context, index) {
                final item = _items[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    item.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    item.body,
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  trailing: Text(
                    item.time,
                    style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                  ),
                );
              },
            ),
    );
  }
}
