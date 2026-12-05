import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemePreferencesService {
  static const _themeModeKey = 'scan_uts_theme_mode';
  late final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<ThemeMode> loadThemeMode() async {
    try {
      final savedMode = await _preferences.getString(_themeModeKey);
      return ThemeMode.values.firstWhere(
        (mode) => mode.name == savedMode,
        orElse: () => ThemeMode.system,
      );
    } on Exception {
      return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _preferences.setString(_themeModeKey, mode.name);
  }
}
