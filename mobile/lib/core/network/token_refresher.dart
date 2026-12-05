import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Memperbarui access token memakai refresh token.
class TokenRefresher {
  TokenRefresher(this._dio, this._storage);

  final Dio _dio;
  final TokenStorage _storage;

  Future<bool>? _inFlight;

  /// Hanya satu proses refresh yang berjalan pada satu waktu (single-flight).
  Future<bool> call() {
    final existing = _inFlight;
    if (existing != null) return existing;
    final future = _refresh().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<bool> _refresh() async {
    final refreshToken = await _storage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final body = response.data;
      final data = body?['data'];
      final tokens = data is Map ? data['tokens'] : null;
      if (tokens is! Map) return false;
      final accessToken = tokens['accessToken'];
      final newRefreshToken = tokens['refreshToken'];
      if (accessToken is! String || newRefreshToken is! String) return false;
      await _storage.saveTokens(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
      );
      return true;
    } on DioException {
      return false;
    }
  }
}
