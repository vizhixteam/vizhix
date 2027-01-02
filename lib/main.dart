import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';

import 'data/library_repository.dart';
import 'screens/main_screen.dart';
import 'theme/app_theme.dart';
import 'data/streak_repository.dart';
import 'data/language_repository.dart';
import 'data/story_repository.dart';
import 'data/language_progress_repository.dart';
import 'data/reader_font_repository.dart';
import 'data/unlock_repository.dart';
import 'data/wallet_repository.dart';
import 'data/subscription_repository.dart';
import 'data/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://hhvfavabopyymtjsahrb.supabase.co',
    publishableKey: 'sb_publishable_NXkgy6IecchqkQgtyzVILg_LL278Gco',
  );

  await Firebase.initializeApp();

  await Supabase.initialize(
    url: 'https://hhvfavabopyymtjsahrb.supabase.co',
    publishableKey: 'sb_publishable_NXkgy6IecchqkQgtyzVILg_LL278Gco',
  );

  Future<void> ensureGuestSession() async {
    final auth = Supabase.instance.client.auth;
    if (auth.currentUser != null) return;
    try {
      await auth.signInAnonymously();
    } catch (e) {
      debugPrint('Guest session failed: $e');
    }
  }

  try {
    await storyRepository.load();
    await unlockRepository.loadFromServer();
    await walletRepository.refreshCoins();
    await ensureGuestSession();
    await subscriptionRepository.init();
    pushService.init();
  } catch (e) {
    debugPrint(
      'Could not load stories: $e',
    ); // app still opens, with an empty list
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await MobileAds.instance.initialize();
  await libraryRepository.load();
  await streakRepository.load();
  await languageRepository.load(storyRepository.all());
  await languageProgressRepository.init();
  await libraryRepository.loadBookmarks();
  await readerFontRepository.load(
    storyRepository.all().expand((s) => s.languages).toSet(),
  );

  runApp(const MyApp()); // use your app's root widget name
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: AppTheme.dark,

      darkTheme: AppTheme.dark,

      themeMode: ThemeMode.dark,

      home: const MainScreen(),
    );
  }
}
