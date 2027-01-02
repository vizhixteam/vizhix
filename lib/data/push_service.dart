import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PushService {
  bool _started = false;

  /// Call once after Firebase and guest sign-in are ready.
  Future<void> init() async {
    if (_started) return;
    _started = true;

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(); // Android 13+ shows the prompt

    await _saveToken(await messaging.getToken());
    await _saveTimezone();

    messaging.onTokenRefresh.listen(_saveToken);

    // Save again when someone signs in on this device
    Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      if (data.session != null) {
        await _saveToken(await FirebaseMessaging.instance.getToken());
        await _saveTimezone();
      }
    });
  }

  Future<void> _saveToken(String? token) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (token == null || user == null) return;
    try {
      await Supabase.instance.client.from('push_tokens').upsert({
        'token': token,
        'user_id': user.id,
        'platform': 'android',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Push token save failed: $e');
    }
  }

  /// Saves the phone's timezone, such as Asia/Kolkata, so reminders use local time.
  Future<void> _saveTimezone() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      await Supabase.instance.client.from('user_timezones').upsert({
        'user_id': user.id,
        'timezone': zone.identifier,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Timezone save failed: $e');
    }
  }
}

final pushService = PushService();
