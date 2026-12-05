import 'package:flutter/material.dart';

/// Palet warna SmartAbsen: gradasi ungu-biru-pink dengan aksen manga.
class AppColors {
  AppColors._();

  // Palet utama
  static const Color violet = Color(0xFF7C4DFF);
  static const Color blue = Color(0xFF4D8DFF);
  static const Color pink = Color(0xFFFF6FB5);
  static const Color mint = Color(0xFF2FD6A0);
  static const Color amber = Color(0xFFFFC93C);
  static const Color danger = Color(0xFFFF4D6D);

  // Manga
  static const Color ink = Color(0xFF15132B); // garis panel (light)
  static const Color inkSoft = Color(0xFFF4F1FF); // garis panel (dark)
  static const Color paper = Color(0xFFFDFBFF);

  // Latar belakang (light)
  static const Color lightBgStart = Color(0xFFF3EEFF);
  static const Color lightBgMid = Color(0xFFE6F0FF);
  static const Color lightBgEnd = Color(0xFFFFE9F4);

  // Latar belakang (dark)
  static const Color darkBgStart = Color(0xFF0E0B1F);
  static const Color darkBgMid = Color(0xFF131A36);
  static const Color darkBgEnd = Color(0xFF2A1030);

  // Permukaan
  static const Color darkSurface = Color(0xFF1A1630);
}
