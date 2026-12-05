import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'manga_toast.dart';
import 'onomatopoeia.dart';

/// Kunci navigator root (dipasang pada GoRouter).
final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

/// Context root navigator — tetap valid walau halaman asal sudah di-pop.
BuildContext? get rootOverlayContext => rootNavigatorKey.currentContext;

/// Menampilkan ledakan onomatopoeia sukses di atas seluruh aplikasi.
void showSuccessBurst([String text = 'SUGOI!']) {
  final context = rootOverlayContext;
  if (context == null) return;
  showOnomatopoeia(context, text: text, color: AppColors.amber);
}

/// Menampilkan toast error. Aman dipanggil walau [context] sudah tidak mounted.
void showErrorToast(BuildContext? context, String message) {
  final target = context ?? rootOverlayContext;
  if (target == null) return;
  MangaToast.show(target, message: message, type: MangaToastType.error);
}

/// Menampilkan toast sukses.
void showSuccessToast(BuildContext? context, String message) {
  final target = context ?? rootOverlayContext;
  if (target == null) return;
  MangaToast.show(target, message: message, type: MangaToastType.success);
}

/// Menampilkan toast info.
void showInfoToast(BuildContext? context, String message) {
  final target = context ?? rootOverlayContext;
  if (target == null) return;
  MangaToast.show(target, message: message, type: MangaToastType.info);
}
