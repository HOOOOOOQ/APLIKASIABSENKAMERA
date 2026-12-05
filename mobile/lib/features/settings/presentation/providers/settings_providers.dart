import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/local_storage.dart';

/// Mengatur tema (system / terang / gelap) dan menyimpannya.
class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(this._storage) : super(_storage.themeMode);

  final LocalStorage _storage;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    await _storage.setThemeMode(mode);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(ref.watch(localStorageProvider)),
);

/// Mengatur bahasa aplikasi (id / en) dan menyimpannya.
class LocaleController extends StateNotifier<Locale> {
  LocaleController(this._storage) : super(_storage.locale);

  final LocalStorage _storage;

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode == state.languageCode) return;
    state = locale;
    await _storage.setLocale(locale);
  }
}

final localeProvider = StateNotifierProvider<LocaleController, Locale>(
  (ref) => LocaleController(ref.watch(localStorageProvider)),
);
