import 'package:flutter/services.dart';

/// Blocks screenshots and screen recording while a secure screen is open.
/// Counts openings, so when one reader replaces another the flag stays on.
class ScreenSecurity {
  static const _channel = MethodChannel('novics/secure');
  static int _count = 0;

  static Future<void> enable() async {
    _count++;
    if (_count == 1) await _send('enable');
  }

  static Future<void> disable() async {
    if (_count == 0) return;
    _count--;
    if (_count == 0) await _send('disable');
  }

  static Future<void> _send(String method) async {
    try {
      await _channel.invokeMethod(method);
    } catch (_) {}
  }
}
