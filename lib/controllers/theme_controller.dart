import 'package:flutter/material.dart';

import '../services/theme_preferences_service.dart';

class ThemeController extends ChangeNotifier {
  ThemeController({required this.preferences, required ThemeMode initialMode})
    : _mode = initialMode;

  final ThemePreferencesService preferences;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    await preferences.saveThemeMode(mode);
  }
}
