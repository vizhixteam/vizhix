import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/main_screen.dart';
import '../theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const MyApp());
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
