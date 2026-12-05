import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/storage/token_storage.dart';
import '../models/auth_session_model.dart';
import '../models/user_model.dart';

/// Kontrak penyimpanan lokal autentikasi (token + cache profil).
abstract class AuthLocalDataSource {
  Future<void> persistSession(AuthSessionModel session);

  Future<void> cacheUser(UserModel user);

  Future<UserModel?> readCachedUser();

  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<void> clear();
}

/// Implementasi berbasis secure storage.
class SecureAuthLocalDataSource implements AuthLocalDataSource {
  SecureAuthLocalDataSource(
    this._tokenStorage, [
    FlutterSecureStorage? secureStorage,
  ]) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _kCachedUser = 'auth_cached_user';

  final TokenStorage _tokenStorage;
  final FlutterSecureStorage _secureStorage;

  @override
  Future<void> persistSession(AuthSessionModel session) async {
    await _tokenStorage.saveTokens(
      accessToken: session.tokens.accessToken,
      refreshToken: session.tokens.refreshToken,
    );
    await cacheUser(session.user);
  }

  @override
  Future<void> cacheUser(UserModel user) =>
      _secureStorage.write(key: _kCachedUser, value: jsonEncode(user.toJson()));

  @override
  Future<UserModel?> readCachedUser() async {
    final raw = await _secureStorage.read(key: _kCachedUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<String?> readAccessToken() => _tokenStorage.readAccessToken();

  @override
  Future<String?> readRefreshToken() => _tokenStorage.readRefreshToken();

  @override
  Future<void> clear() async {
    await _tokenStorage.clear();
    await _secureStorage.delete(key: _kCachedUser);
  }
}
