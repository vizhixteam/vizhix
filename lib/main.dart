import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'data/library_repository.dart';
import 'screens/main_screen.dart';
import 'theme/app_theme.dart';
import 'data/streak_repository.dart';
import 'data/language_repository.dart';
import 'data/story_repository.dart';
import 'data/language_progress_repository.dart';
import 'data/reader_font_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await MobileAds.instance.initialize();
  await libraryRepository.load();
  await streakRepository.load();
  await languageRepository.load(storyRepository.all());
  await libraryRepository.load();
  await streakRepository.load();
  await languageRepository.load(storyRepository.all());
  await languageProgressRepository.load();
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
