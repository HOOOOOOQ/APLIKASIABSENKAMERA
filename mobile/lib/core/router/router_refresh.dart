import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier yang memberi tahu GoRouter untuk mengevaluasi ulang redirect
/// (dipanggil saat status autentikasi / kunci aplikasi berubah).
class AppRouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerRefreshProvider = Provider<AppRouterRefresh>((ref) {
  final notifier = AppRouterRefresh();
  ref.onDispose(notifier.dispose);
  return notifier;
});
