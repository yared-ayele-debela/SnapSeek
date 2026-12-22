import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Manages the app's Material 3 [ThemeMode] (System / Light / Dark),
/// persisted locally in Drift `app_settings`.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _loadPersistedThemeMode();
    return ThemeMode.system;
  }

  Future<void> _loadPersistedThemeMode() async {
    try {
      final saved = await ref
          .read(appDatabaseProvider)
          .getSetting(AppSettingKeys.themeMode);
      if (!ref.mounted || saved == null) {
        return;
      }
      state = _fromStorage(saved);
    } catch (_) {
      // Fall back to system theme safely.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref
        .read(appDatabaseProvider)
        .setSetting(AppSettingKeys.themeMode, _toStorage(mode));
  }

  static ThemeMode _fromStorage(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _toStorage(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
