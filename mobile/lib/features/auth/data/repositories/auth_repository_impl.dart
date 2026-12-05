import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/google_auth_service.dart';
import '../models/auth_session_model.dart';

/// Implementasi repository: menggabungkan remote, local, dan Google SDK.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
    required GoogleAuthService googleAuth,
  })  : _remote = remote,
        _local = local,
        _googleAuth = googleAuth;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final GoogleAuthService _googleAuth;

  @override
  Future<Result<AuthSession>> loginWithEmail({
    required String email,
    required String password,
  }) =>
      _run(() async {
        final session = await _remote.loginWithEmail(
          email: email.trim(),
          password: password,
        );
        await _local.persistSession(session);
        return session;
      });

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  }) =>
      _run(() async {
        final session = await _remote.register(
          name: name.trim(),
          email: email.trim(),
          password: password,
        );
        await _local.persistSession(session);
        return session;
      });

  @override
  Future<Result<AuthSession>> loginWithGoogle() => _run(() async {
        final idToken = await _googleAuth.signInAndGetIdToken();
        if (idToken == null) {
          throw const GoogleAuthException(
            'Login Google dibatalkan.',
            code: 'GOOGLE_CANCELLED',
          );
        }
        final session = await _remote.loginWithGoogle(idToken);
        await _local.persistSession(session);
        return session;
      });

  @override
  Future<Result<AuthSession?>> restoreSession() => _run(() async {
        final accessToken = await _local.readAccessToken();
        if (accessToken == null || accessToken.isEmpty) return null;

        final refreshToken = await _local.readRefreshToken();
        try {
          final user = await _remote.getMe();
          await _local.cacheUser(user);
          return AuthSessionModel(
            user: user,
            tokens: AuthTokensModel(
              accessToken: accessToken,
              refreshToken: refreshToken ?? '',
            ),
          );
        } on UnauthorizedException {
          // Token tidak valid dan refresh gagal — bersihkan sesi.
          await _local.clear();
          return null;
        } on NetworkException {
          // Offline: pakai profil yang di-cache selama token masih ada.
          final cached = await _local.readCachedUser();
          if (cached == null) rethrow;
          return AuthSessionModel(
            user: cached,
            tokens: AuthTokensModel(
              accessToken: accessToken,
              refreshToken: refreshToken ?? '',
            ),
          );
        }
      });

  @override
  Future<Result<void>> logout({bool allDevices = false}) => _run(() async {
        final refreshToken = await _local.readRefreshToken();
        try {
          await _remote.logout(
            refreshToken: refreshToken,
            allDevices: allDevices,
          );
        } on AppException {
          // Sesi lokal tetap dibersihkan walau server gagal dihubungi.
        }
        await _googleAuth.signOut();
        await _local.clear();
      });

  @override
  Future<Result<String?>> requestPasswordOtp(String email) =>
      _run(() => _remote.requestPasswordOtp(email.trim()));

  @override
  Future<Result<String>> verifyPasswordOtp({
    required String email,
    required String otp,
  }) =>
      _run(() => _remote.verifyPasswordOtp(email: email.trim(), otp: otp));

  @override
  Future<Result<void>> resetPassword({
    required String resetToken,
    required String newPassword,
  }) =>
      _run(
        () => _remote.resetPassword(
          resetToken: resetToken,
          newPassword: newPassword,
        ),
      );

  @override
  Future<Result<User>> submitOnboarding(OnboardingInput input) => _run(() async {
        final user = await _remote.submitOnboarding(input);
        await _local.cacheUser(user);
        return user;
      });

  @override
  Future<Result<User>> refreshProfile() => _run(() async {
        final user = await _remote.getMe();
        await _local.cacheUser(user);
        return user;
      });

  @override
  Future<Result<User>> updateProfile(ProfileInput input) => _run(() async {
        final user = await _remote.updateProfile(input);
        await _local.cacheUser(user);
        return user;
      });

  @override
  Future<Result<int>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _run(
        () => _remote.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
      );

  @override
  Future<Result<List<DeviceSession>>> getSessions() =>
      _run(() => _remote.getSessions());

  @override
  Future<Result<void>> revokeSession(String sessionId) =>
      _run(() => _remote.revokeSession(sessionId));

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on GoogleAuthException catch (e) {
      return FailureResult(GoogleFailure(e.message, code: e.code));
    } on Object catch (error) {
      return FailureResult(mapExceptionToFailure(error));
    }
  }
}
