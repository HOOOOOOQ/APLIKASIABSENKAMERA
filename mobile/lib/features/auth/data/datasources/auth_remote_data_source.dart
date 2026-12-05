import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/auth_session.dart';
import '../models/auth_session_model.dart';
import '../models/user_model.dart';

/// Kontrak sumber data remote autentikasi.
abstract class AuthRemoteDataSource {
  Future<AuthSessionModel> loginWithEmail({
    required String email,
    required String password,
  });

  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthSessionModel> loginWithGoogle(String idToken);

  Future<AuthSessionModel> refreshSession(String refreshToken);

  Future<void> logout({String? refreshToken, bool allDevices = false});

  Future<String?> requestPasswordOtp(String email);

  Future<String> verifyPasswordOtp({required String email, required String otp});

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  });

  Future<UserModel> submitOnboarding(OnboardingInput input);

  Future<UserModel> getMe();

  Future<UserModel> updateProfile(ProfileInput input);

  /// Mengembalikan jumlah sesi lain yang dicabut setelah ganti kata sandi.
  Future<int> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<List<DeviceSessionModel>> getSessions();

  Future<void> revokeSession(String sessionId);
}

/// Implementasi berbasis Dio. Semua error Dio dikonversi ke [AppException].
class DioAuthRemoteDataSource implements AuthRemoteDataSource {
  DioAuthRemoteDataSource(this._dio);

  final Dio _dio;

  @override
  Future<AuthSessionModel> loginWithEmail({
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final data = await _post(
          '/auth/login',
          {'email': email, 'password': password},
        );
        return AuthSessionModel.fromJson(data);
      });

  @override
  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final data = await _post(
          '/auth/register',
          {'name': name, 'email': email, 'password': password},
        );
        return AuthSessionModel.fromJson(data);
      });

  @override
  Future<AuthSessionModel> loginWithGoogle(String idToken) =>
      _guard(() async {
        final data = await _post('/auth/google', {'idToken': idToken});
        return AuthSessionModel.fromJson(data);
      });

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) =>
      _guard(() async {
        final data = await _post(
          '/auth/refresh',
          {'refreshToken': refreshToken},
        );
        return AuthSessionModel.fromJson(data);
      });

  @override
  Future<void> logout({String? refreshToken, bool allDevices = false}) =>
      _guard(() async {
        if (allDevices) {
          await _dio.post<Map<String, dynamic>>('/auth/logout-all');
          return;
        }
        await _dio.post<Map<String, dynamic>>(
          '/auth/logout',
          data: {if (refreshToken != null) 'refreshToken': refreshToken},
        );
      });

  @override
  Future<String?> requestPasswordOtp(String email) => _guard(() async {
        final data = await _post('/auth/forgot-password', {'email': email});
        return data['debugOtp'] as String?;
      });

  @override
  Future<String> verifyPasswordOtp({
    required String email,
    required String otp,
  }) =>
      _guard(() async {
        final data = await _post(
          '/auth/verify-otp',
          {'email': email, 'otp': otp},
        );
        final resetToken = data['resetToken'];
        if (resetToken is! String || resetToken.isEmpty) {
          throw const ServerException(
            'Respons server tidak berisi reset token.',
            code: 'BAD_RESPONSE',
          );
        }
        return resetToken;
      });

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) =>
      _guard(() async {
        await _post(
          '/auth/reset-password',
          {'resetToken': resetToken, 'newPassword': newPassword},
        );
      });

  @override
  Future<UserModel> submitOnboarding(OnboardingInput input) =>
      _guard(() async {
        final data = await _post('/users/onboarding', input.toJson());
        return UserModel.fromJson(data['user'] as Map<String, dynamic>);
      });

  @override
  Future<UserModel> getMe() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/auth/me');
        final data = _unwrap(response);
        return UserModel.fromJson(data['user'] as Map<String, dynamic>);
      });

  @override
  Future<UserModel> updateProfile(ProfileInput input) => _guard(() async {
        final data = await _put('/users/me', input.toJson());
        return UserModel.fromJson(data['user'] as Map<String, dynamic>);
      });

  @override
  Future<int> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _guard(() async {
        final data = await _put('/users/me/password', {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        });
        final revoked = data['revokedSessions'];
        return revoked is num ? revoked.toInt() : 0;
      });

  @override
  Future<List<DeviceSessionModel>> getSessions() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/auth/sessions');
        final data = _unwrap(response);
        final sessions = data['sessions'];
        if (sessions is! List) return const [];
        return sessions
            .whereType<Map<String, dynamic>>()
            .map(DeviceSessionModel.fromJson)
            .toList();
      });

  @override
  Future<void> revokeSession(String sessionId) => _guard(() async {
        await _dio.delete<Map<String, dynamic>>('/auth/sessions/$sessionId');
      });

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: body);
    return _unwrap(response);
  }

  Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _dio.put<Map<String, dynamic>>(path, data: body);
    return _unwrap(response);
  }

  /// Membuka amplop `{ success, data }` dari backend.
  Map<String, dynamic> _unwrap(Response<Map<String, dynamic>> response) {
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) return data;
    throw const ServerException(
      'Format respons server tidak dikenali.',
      code: 'BAD_RESPONSE',
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
