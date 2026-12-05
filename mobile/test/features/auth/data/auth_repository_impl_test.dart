import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/exceptions.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/error/result.dart';
import 'package:smart_absen/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:smart_absen/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:smart_absen/features/auth/data/datasources/google_auth_service.dart';
import 'package:smart_absen/features/auth/data/models/auth_session_model.dart';
import 'package:smart_absen/features/auth/data/models/user_model.dart';
import 'package:smart_absen/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:smart_absen/features/auth/domain/entities/auth_session.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';

/// Remote palsu yang bisa diatur hasil / error-nya per operasi.
class FakeRemote implements AuthRemoteDataSource {
  Object? getMeError;
  UserModel getMeResult = const UserModel(
    id: 'u1',
    name: 'Budi',
    email: 'budi@sekolah.sch.id',
    status: AccountStatus.active,
  );
  AuthSessionModel session = const AuthSessionModel(
    user: UserModel(
      id: 'u1',
      name: 'Budi',
      email: 'budi@sekolah.sch.id',
      status: AccountStatus.active,
    ),
    tokens: AuthTokensModel(
      accessToken: 'access',
      refreshToken: 'refresh',
    ),
  );
  int logoutCalls = 0;
  Object? logoutError;

  @override
  Future<AuthSessionModel> loginWithEmail({
    required String email,
    required String password,
  }) async =>
      session;

  @override
  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      session;

  @override
  Future<AuthSessionModel> loginWithGoogle(String idToken) async => session;

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) async =>
      session;

  @override
  Future<void> logout({String? refreshToken, bool allDevices = false}) async {
    logoutCalls++;
    final error = logoutError;
    if (error != null) throw error;
  }

  @override
  Future<String?> requestPasswordOtp(String email) async => null;

  @override
  Future<String> verifyPasswordOtp({
    required String email,
    required String otp,
  }) async =>
      'reset-token';

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {}

  @override
  Future<UserModel> submitOnboarding(OnboardingInput input) async =>
      getMeResult;

  @override
  Future<UserModel> getMe() async {
    final error = getMeError;
    if (error != null) throw error;
    return getMeResult;
  }

  @override
  Future<List<DeviceSessionModel>> getSessions() async => const [];

  @override
  Future<void> revokeSession(String sessionId) async {}
}

class FakeLocal implements AuthLocalDataSource {
  String? accessToken;
  String? refreshToken;
  UserModel? cachedUser;
  bool cleared = false;
  int persistCalls = 0;

  @override
  Future<void> persistSession(AuthSessionModel session) async {
    persistCalls++;
    accessToken = session.tokens.accessToken;
    refreshToken = session.tokens.refreshToken;
    cachedUser = session.user;
  }

  @override
  Future<void> cacheUser(UserModel user) async => cachedUser = user;

  @override
  Future<UserModel?> readCachedUser() async => cachedUser;

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> clear() async {
    cleared = true;
    accessToken = null;
    refreshToken = null;
    cachedUser = null;
  }
}

class FakeGoogleAuth implements GoogleAuthService {
  FakeGoogleAuth({this.idToken = 'google-id-token', this.exception});

  final String? idToken;
  final Object? exception;
  bool signedOut = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> signInAndGetIdToken() async {
    final error = exception;
    if (error != null) throw error;
    return idToken;
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

void main() {
  late FakeRemote remote;
  late FakeLocal local;
  late FakeGoogleAuth google;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = FakeRemote();
    local = FakeLocal();
    google = FakeGoogleAuth();
    repository = AuthRepositoryImpl(
      remote: remote,
      local: local,
      googleAuth: google,
    );
  });

  group('loginWithEmail', () {
    test('menyimpan token & cache profil saat berhasil', () async {
      final result = await repository.loginWithEmail(
        email: 'budi@sekolah.sch.id',
        password: 'rahasia123',
      );

      expect(result, isA<Success<AuthSession>>());
      expect(local.accessToken, 'access');
      expect(local.refreshToken, 'refresh');
      expect(local.cachedUser?.email, 'budi@sekolah.sch.id');
    });
  });

  group('loginWithGoogle', () {
    test('mengembalikan GoogleFailure saat pengguna membatalkan', () async {
      google = FakeGoogleAuth(
        exception: const GoogleAuthException(
          'Login Google dibatalkan.',
          code: 'GOOGLE_CANCELLED',
        ),
      );
      repository = AuthRepositoryImpl(
        remote: remote,
        local: local,
        googleAuth: google,
      );

      final result = await repository.loginWithGoogle();

      expect(result.failureOrNull, isA<GoogleFailure>());
      expect(result.failureOrNull?.code, 'GOOGLE_CANCELLED');
    });

    test('menolak idToken null', () async {
      repository = AuthRepositoryImpl(
        remote: remote,
        local: local,
        googleAuth: FakeGoogleAuth(idToken: null),
      );

      final result = await repository.loginWithGoogle();

      expect(result.failureOrNull, isA<GoogleFailure>());
    });
  });

  group('restoreSession', () {
    test('null bila tidak ada token', () async {
      final result = await repository.restoreSession();
      expect(result.dataOrNull, isNull);
      expect(result.isSuccess, isTrue);
    });

    test('memakai cache saat offline', () async {
      local.accessToken = 'access';
      local.cachedUser = remote.getMeResult;
      remote.getMeError = const NetworkException();

      final result = await repository.restoreSession();

      expect(result.dataOrNull?.user.email, 'budi@sekolah.sch.id');
      expect(local.cleared, isFalse);
    });

    test('membersihkan sesi saat token ditolak server', () async {
      local.accessToken = 'access';
      remote.getMeError = const UnauthorizedException();

      final result = await repository.restoreSession();

      expect(result.dataOrNull, isNull);
      expect(local.cleared, isTrue);
    });

    test('gagal bila offline dan tidak ada cache', () async {
      local.accessToken = 'access';
      remote.getMeError = const NetworkException();

      final result = await repository.restoreSession();

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });

  group('logout', () {
    test('membersihkan storage lokal walau server gagal', () async {
      local.accessToken = 'access';
      remote.logoutError = const NetworkException();

      final result = await repository.logout();

      expect(result.isSuccess, isTrue);
      expect(local.cleared, isTrue);
      expect(google.signedOut, isTrue);
      expect(remote.logoutCalls, 1);
    });
  });
}
