import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// ThemeExtension yang menyimpan seluruh token tampilan glassy-manga.
@immutable
class GlassTheme extends ThemeExtension<GlassTheme> {
  const GlassTheme({
    required this.backgroundGradient,
    required this.accentGradient,
    required this.glassColor,
    required this.glassColorStrong,
    required this.borderColor,
    required this.shadowColor,
    required this.screentoneColor,
    required this.inkColor,
    required this.captionColor,
    required this.blurSigma,
    required this.radius,
  });

  /// Gradasi latar halaman.
  final LinearGradient backgroundGradient;

  /// Gradasi tombol utama & aksen.
  final LinearGradient accentGradient;

  /// Warna isi kartu kaca (transparan).
  final Color glassColor;

  /// Versi lebih pekat untuk app bar / bottom nav.
  final Color glassColorStrong;

  /// Garis tepi putih tipis.
  final Color borderColor;

  /// Bayangan halus.
  final Color shadowColor;

  /// Titik screentone pada latar.
  final Color screentoneColor;

  /// Garis tinta panel manga.
  final Color inkColor;

  /// Kotak caption kuning khas komik.
  final Color captionColor;

  /// Kekuatan blur BackdropFilter.
  final double blurSigma;

  /// Radius sudut kartu.
  final double radius;

  static GlassTheme of(BuildContext context) =>
      Theme.of(context).extension<GlassTheme>()!;

  static final GlassTheme light = GlassTheme(
    backgroundGradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.lightBgStart,
        AppColors.lightBgMid,
        AppColors.lightBgEnd,
      ],
    ),
    accentGradient: const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [AppColors.violet, AppColors.blue, AppColors.pink],
    ),
    glassColor: Colors.white.withValues(alpha: 0.55),
    glassColorStrong: Colors.white.withValues(alpha: 0.78),
    borderColor: Colors.white.withValues(alpha: 0.85),
    shadowColor: AppColors.violet.withValues(alpha: 0.16),
    screentoneColor: AppColors.violet.withValues(alpha: 0.13),
    inkColor: AppColors.ink,
    captionColor: AppColors.amber,
    blurSigma: 18,
    radius: 22,
  );

  static final GlassTheme dark = GlassTheme(
    backgroundGradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.darkBgStart,
        AppColors.darkBgMid,
        AppColors.darkBgEnd,
      ],
    ),
    accentGradient: const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [AppColors.violet, AppColors.blue, AppColors.pink],
    ),
    glassColor: Colors.white.withValues(alpha: 0.08),
    glassColorStrong: const Color(0xFF1A1630).withValues(alpha: 0.82),
    borderColor: Colors.white.withValues(alpha: 0.22),
    shadowColor: Colors.black.withValues(alpha: 0.4),
    screentoneColor: Colors.white.withValues(alpha: 0.07),
    inkColor: AppColors.inkSoft,
    captionColor: AppColors.amber,
    blurSigma: 18,
    radius: 22,
  );

  @override
  GlassTheme copyWith({
    LinearGradient? backgroundGradient,
    LinearGradient? accentGradient,
    Color? glassColor,
    Color? glassColorStrong,
    Color? borderColor,
    Color? shadowColor,
    Color? screentoneColor,
    Color? inkColor,
    Color? captionColor,
    double? blurSigma,
    double? radius,
  }) {
    return GlassTheme(
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      accentGradient: accentGradient ?? this.accentGradient,
      glassColor: glassColor ?? this.glassColor,
      glassColorStrong: glassColorStrong ?? this.glassColorStrong,
      borderColor: borderColor ?? this.borderColor,
      shadowColor: shadowColor ?? this.shadowColor,
      screentoneColor: screentoneColor ?? this.screentoneColor,
      inkColor: inkColor ?? this.inkColor,
      captionColor: captionColor ?? this.captionColor,
      blurSigma: blurSigma ?? this.blurSigma,
      radius: radius ?? this.radius,
    );
  }

  @override
  GlassTheme lerp(covariant ThemeExtension<GlassTheme>? other, double t) {
    if (other is! GlassTheme) return this;
    return GlassTheme(
      backgroundGradient:
          LinearGradient.lerp(backgroundGradient, other.backgroundGradient, t)!,
      accentGradient:
          LinearGradient.lerp(accentGradient, other.accentGradient, t)!,
      glassColor: Color.lerp(glassColor, other.glassColor, t)!,
      glassColorStrong:
          Color.lerp(glassColorStrong, other.glassColorStrong, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      screentoneColor: Color.lerp(screentoneColor, other.screentoneColor, t)!,
      inkColor: Color.lerp(inkColor, other.inkColor, t)!,
      captionColor: Color.lerp(captionColor, other.captionColor, t)!,
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t) ?? blurSigma,
      radius: lerpDouble(radius, other.radius, t) ?? radius,
    );
  }
}
