import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.createdAt,
    required this.isRead,
  });

  String? get seriesId => data['series_id'] as String?;
}

class NotificationsRepository extends ChangeNotifier {
  List<AppNotification> _items = [];
  bool loading = false;

  List<AppNotification> get items => _items;

  Future<void> load() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _items = [];
      notifyListeners();
      return;
    }

    loading = true;
    notifyListeners();
    try {
      final rows = await Supabase.instance.client
          .from('notifications')
          .select('id, type, title, body, data, read_at, created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100)
          .timeout(const Duration(seconds: 10));

      _items = rows
          .map(
            (r) => AppNotification(
              id: r['id'] as String,
              type: r['type'] as String,
              title: r['title'] as String,
              body: (r['body'] as String?) ?? '',
              data: Map<String, dynamic>.from((r['data'] as Map?) ?? {}),
              createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
              isRead: r['read_at'] != null,
            ),
          )
          .toList();
    } catch (e) {
      debugPrint('Notifications load failed: $e');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Marks every unread notification as read, on the server and on screen.
  Future<void> markAllRead() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('user_id', user.id)
          .isFilter('read_at', null);

      _items = [
        for (final n in _items)
          AppNotification(
            id: n.id,
            type: n.type,
            title: n.title,
            body: n.body,
            data: n.data,
            createdAt: n.createdAt,
            isRead: true,
          ),
      ];
      notifyListeners();
    } catch (e) {
      debugPrint('Mark read failed: $e');
    }
  }
}

final notificationsRepository = NotificationsRepository();
