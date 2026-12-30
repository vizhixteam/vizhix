import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile_service.dart';
import '../screens/profile_setup_screen.dart';
import '../widgets/sign_in_sheet.dart';

/// True only for a real account (Google or email), not a guest session.
bool hasRealAccount() {
  final user = Supabase.instance.client.auth.currentUser;
  return user != null && !user.isAnonymous;
}

/// Asks a guest to sign in. Returns true once a real account is signed in.
Future<bool> requireSignIn(
  BuildContext context, {
  String reason = 'to continue',
}) async {
  if (hasRealAccount()) return true;

  final ok = await showSignInSheet(context, reason: reason);
  if (ok != true || !context.mounted) return false;
  if (!hasRealAccount()) return false; // browser sign-in not finished yet

  await _ensureUsername(context);
  return true;
}

/// New accounts have no username yet, so ask for one once.
Future<void> _ensureUsername(BuildContext context) async {
  final profile = await ProfileService().loadMine();
  if (profile == null || profile.username != null) return;
  if (!context.mounted) return;

  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const ProfileSetupScreen(isNew: true)),
  );
}
