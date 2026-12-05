import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wrapper tipis di atas SharedPreferences untuk preferensi ringan
/// (tema, bahasa, flag onboarding). Token & PIN disimpan di secure storage.
class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _kHasSeenOnboarding = 'has_seen_onboarding';
  static const _kThemeMode = 'theme_mode';
  static const _kLocale = 'locale';

  static Future<LocalStorage> create() async =>
      LocalStorage(await SharedPreferences.getInstance());

  bool get hasSeenOnboarding => _prefs.getBool(_kHasSeenOnboarding) ?? false;

  Future<void> setHasSeenOnboarding(bool value) =>
      _prefs.setBool(_kHasSeenOnboarding, value);

  ThemeMode get themeMode {
    final raw = _prefs.getString(_kThemeMode);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_kThemeMode, mode.name);

  Locale get locale {
    final raw = _prefs.getString(_kLocale);
    return raw == 'en' ? const Locale('en') : const Locale('id');
  }

  Future<void> setLocale(Locale locale) =>
      _prefs.setString(_kLocale, locale.languageCode);
}

/// Di-override di `main.dart` setelah SharedPreferences siap.
final localStorageProvider = Provider<LocalStorage>(
  (ref) => throw UnimplementedError(
    'localStorageProvider harus di-override di main.dart / test.',
  ),
);
