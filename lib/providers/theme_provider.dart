import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  final SharedPreferences prefs;
  ThemeProvider(this.prefs);
  ThemeMode get mode {
    switch (prefs.getString('themeMode')) {
      case 'system':
        return ThemeMode.system;
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return (prefs.getBool('darkMode') ?? false)
            ? ThemeMode.dark
            : ThemeMode.light;
    }
  }

  bool get dark => mode == ThemeMode.dark;
  bool get arabic => prefs.getString('language') == 'ar';
  Future<void> setMode(ThemeMode value) async {
    await prefs.setString('themeMode', value.name);
    notifyListeners();
  }

  Future<void> setDark(bool value) =>
      setMode(value ? ThemeMode.dark : ThemeMode.light);
  Future<void> setArabic(bool value) async {
    await prefs.setString('language', value ? 'ar' : 'en');
    notifyListeners();
  }
}
