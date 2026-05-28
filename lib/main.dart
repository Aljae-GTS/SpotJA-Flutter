import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';
import 'screens/splash_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('dark_mode') ?? true;
  runApp(SpotJAApp(isDark: isDark));
}

class SpotJAApp extends StatefulWidget {
  final bool isDark;
  const SpotJAApp({super.key, required this.isDark});

  static _SpotJAAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_SpotJAAppState>();

  @override
  State<SpotJAApp> createState() => _SpotJAAppState();
}

class _SpotJAAppState extends State<SpotJAApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDark;
  }

  Future<void> toggleTheme() async {
    setState(() => _isDark = !_isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDark);
  }

  bool get isDark => _isDark;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpotJA',
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
