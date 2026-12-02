import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';

/// App-wide settings: theme mode (system / light / dark), locale and
/// the signed-in flag. Persisted with shared_preferences.
class AppSettings extends ChangeNotifier {
  static const _keyTheme = 'themeMode';
  static const _keyLocale = 'locale';
  static const _keySignedIn = 'signedIn';
  static const _keyOnboarded = 'onboarded';

  AppSettings(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode get themeMode {
    final stored = _prefs.getString(_keyTheme);
    switch (stored) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  set themeMode(ThemeMode mode) {
    _prefs.setString(_keyTheme, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    });
    notifyListeners();
  }

  Locale get locale {
    final stored = _prefs.getString(_keyLocale);
    if (stored != null && supportedLocales.any((l) => l.languageCode == stored)) {
      return Locale(stored);
    }
    return const Locale('en');
  }

  set locale(Locale value) {
    _prefs.setString(_keyLocale, value.languageCode);
    notifyListeners();
  }

  bool get signedIn => _prefs.getBool(_keySignedIn) ?? false;
  set signedIn(bool value) => _prefs.setBool(_keySignedIn, value);

  bool get onboarded => _prefs.getBool(_keyOnboarded) ?? false;
  set onboarded(bool value) => _prefs.setBool(_keyOnboarded, value);

  static Future<AppSettings> load() async {
    return AppSettings(await SharedPreferences.getInstance());
  }
}
