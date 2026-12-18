import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  ThemeService._();

  static final ThemeService instance = ThemeService._();
  static const String _isDarkModeKey = 'isDarkMode';

  Future<bool> getIsDarkMode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_isDarkModeKey) ?? false;
  }

  Future<bool> setIsDarkMode(bool isDarkMode) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.setBool(_isDarkModeKey, isDarkMode);
  }
}
