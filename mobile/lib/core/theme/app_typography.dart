import 'package:flutter/material.dart';

/// Nama keluarga font (dibundel di assets/fonts, lihat pubspec.yaml).
class AppFonts {
  AppFonts._();

  /// Judul bergaya komik.
  static const String display = 'Bangers';

  /// Teks isi.
  static const String body = 'Comic Neue';

  /// Label, tombol, dan teks kecil.
  static const String label = 'M PLUS Rounded 1c';
}

/// TextTheme: judul memakai Bangers, isi Comic Neue, label M PLUS Rounded 1c.
class AppTypography {
  AppTypography._();

  static TextTheme textTheme(Color color) {
    TextStyle display(double size) => TextStyle(
          fontFamily: AppFonts.display,
          fontSize: size,
          letterSpacing: 1.2,
          height: 1.1,
          color: color,
        );

    TextStyle label(double size, FontWeight weight) => TextStyle(
          fontFamily: AppFonts.label,
          fontSize: size,
          fontWeight: weight,
          height: 1.3,
          color: color,
        );

    TextStyle body(double size, {FontWeight weight = FontWeight.w400}) =>
        TextStyle(
          fontFamily: AppFonts.body,
          fontSize: size,
          fontWeight: weight,
          height: 1.45,
          color: color,
        );

    return TextTheme(
      displayLarge: display(56),
      displayMedium: display(44),
      displaySmall: display(36),
      headlineLarge: display(32),
      headlineMedium: display(28),
      headlineSmall: display(24),
      titleLarge: label(20, FontWeight.w700),
      titleMedium: label(16, FontWeight.w700),
      titleSmall: label(14, FontWeight.w500),
      bodyLarge: body(16),
      bodyMedium: body(14),
      bodySmall: body(12),
      labelLarge: label(14, FontWeight.w700),
      labelMedium: label(12, FontWeight.w500),
      labelSmall: label(11, FontWeight.w500),
    );
  }
}
