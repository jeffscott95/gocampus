import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'theme_mode';

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  ThemeProvider() {
    _loadTheme();
  }

  // =========================================================
  // CHARGER LE THÈME SAUVEGARDÉ
  // =========================================================

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    final savedTheme = prefs.getString(_themeKey);

    if (savedTheme == null) {
      _themeMode = ThemeMode.system;
    } else {
      switch (savedTheme) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;

        case 'dark':
          _themeMode = ThemeMode.dark;
          break;

        case 'system':
        default:
          _themeMode = ThemeMode.system;
      }
    }

    notifyListeners();
  }

  // =========================================================
  // CHANGER LE THÈME
  // =========================================================

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;

    notifyListeners();

    final prefs = await SharedPreferences.getInstance();

    String value;

    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;

      case ThemeMode.dark:
        value = 'dark';
        break;

      case ThemeMode.system:
        value = 'system';
        break;
    }

    await prefs.setString(
      _themeKey,
      value,
    );
  }
}