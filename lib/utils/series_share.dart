import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Opens the share sheet and counts the share for trending.
/// The count is skipped if the device is offline, but sharing still works.
/// It counts when the share sheet opens, because the system doesn't always
/// report whether the share was sent.
Future<void> shareSeries(String seriesId, String text) async {
  await SharePlus.instance.share(ShareParams(text: text));

  try {
    await Supabase.instance.client.rpc(
      'record_series_share',
      params: {'p_series': seriesId},
    );
  } catch (e) {
    debugPrint('Share not recorded: $e');
  }
}
