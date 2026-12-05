import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Menyisipkan `Authorization: Bearer <accessToken>` dan me-refresh token
/// secara otomatis saat server membalas 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.tokenStorage,
    required this.refreshTokens,
    required this.retry,
    required this.onSessionExpired,
  });

  final TokenStorage tokenStorage;
  final Future<bool> Function() refreshTokens;
  final Future<Response<dynamic>> Function(RequestOptions options) retry;
  final void Function() onSessionExpired;

  static const _kSkipAuth = 'skipAuth';
  static const _kRetried = 'retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_kSkipAuth] != true) {
      final token = await tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final canRetry = err.response?.statusCode == 401 &&
        options.extra[_kSkipAuth] != true &&
        options.extra[_kRetried] != true &&
        !options.path.contains('/auth/refresh');

    if (canRetry) {
      final refreshed = await refreshTokens();
      if (refreshed) {
        final token = await tokenStorage.readAccessToken();
        final retryOptions = options.copyWith(
          headers: {...options.headers, 'Authorization': 'Bearer $token'},
          extra: {...options.extra, _kRetried: true},
        );
        try {
          final response = await retry(retryOptions);
          return handler.resolve(response);
        } on DioException catch (e) {
          return handler.next(e);
        }
      }
      onSessionExpired();
    }
    handler.next(err);
  }
}
