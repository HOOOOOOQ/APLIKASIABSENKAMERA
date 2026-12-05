import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';
import 'token_refresher.dart';

/// Secure storage untuk token JWT.
final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

/// Dio polos tanpa interceptor autentikasi — dipakai untuk refresh token
/// supaya tidak terjadi rekursi.
final plainDioProvider = Provider<Dio>((ref) => _createDio());

final tokenRefresherProvider = Provider<TokenRefresher>(
  (ref) => TokenRefresher(
    ref.watch(plainDioProvider),
    ref.watch(tokenStorageProvider),
  ),
);

/// Penghitung yang bertambah setiap kali sesi benar-benar habis (refresh gagal).
/// AuthController listens ke provider ini untuk memaksa logout.
final sessionExpiredProvider = StateProvider<int>((ref) => 0);

/// Dio utama aplikasi.
final dioProvider = Provider<Dio>((ref) {
  final dio = _createDio();
  final tokenStorage = ref.watch(tokenStorageProvider);
  dio.interceptors.add(
    AuthInterceptor(
      tokenStorage: tokenStorage,
      refreshTokens: ref.watch(tokenRefresherProvider).call,
      retry: dio.fetch<dynamic>,
      onSessionExpired: () =>
          ref.read(sessionExpiredProvider.notifier).state++,
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: false, // jangan bocorkan Authorization
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        logPrint: (object) => debugPrint('$object'),
      ),
    );
  }
  return dio;
});

Dio _createDio() {
  return Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        // User-Agent bawaan Dart hanya "Dart/x.y (dart:io)"; ganti agar sesi
        // login di halaman "Sesi login" lebih mudah dikenali.
        // (Fase 3: dilengkapi model perangkat & device ID.)
        'User-Agent': 'SmartAbsen/1.0.0 (mobile)',
      },
    ),
  );
}
