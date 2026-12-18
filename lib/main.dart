import 'package:flutter/material.dart';

import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.initialize();
  final isDarkMode = await ThemeService.instance.getIsDarkMode();
  runApp(EventReminderApp(initialDarkMode: isDarkMode));
}

class EventReminderApp extends StatefulWidget {
  const EventReminderApp({super.key, required this.initialDarkMode});

  final bool initialDarkMode;

  @override
  State<EventReminderApp> createState() => _EventReminderAppState();
}

class _EventReminderAppState extends State<EventReminderApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
  }

  Future<void> _setTheme(bool isDarkMode) async {
    setState(() => _isDarkMode = isDarkMode);
    await ThemeService.instance.setIsDarkMode(isDarkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Event Reminder',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.green,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routes: {'/history': (_) => const HistoryScreen()},
      home: HomeScreen(isDark: _isDarkMode, onThemeChanged: _setTheme),
    );
  }
}
