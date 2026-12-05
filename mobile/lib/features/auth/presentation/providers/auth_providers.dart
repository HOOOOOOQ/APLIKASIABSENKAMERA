import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/router/router_refresh.dart';
import '../../data/datasources/auth_local_data_source.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/datasources/google_auth_service.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_controller.dart';
import 'auth_state.dart';

// ---------------------------------------------------------------- Data layer
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => DioAuthRemoteDataSource(ref.watch(dioProvider)),
);

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>(
  (ref) => SecureAuthLocalDataSource(ref.watch(tokenStorageProvider)),
);

final googleAuthServiceProvider = Provider<GoogleAuthService>(
  (ref) => GoogleAuthService(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    remote: ref.watch(authRemoteDataSourceProvider),
    local: ref.watch(authLocalDataSourceProvider),
    googleAuth: ref.watch(googleAuthServiceProvider),
  ),
);

// ------------------------------------------------------------------ Use case
final loginWithEmailProvider = Provider<LoginWithEmail>(
  (ref) => LoginWithEmail(ref.watch(authRepositoryProvider)),
);
final registerProvider = Provider<Register>(
  (ref) => Register(ref.watch(authRepositoryProvider)),
);
final loginWithGoogleProvider = Provider<LoginWithGoogle>(
  (ref) => LoginWithGoogle(ref.watch(authRepositoryProvider)),
);
final restoreSessionProvider = Provider<RestoreSession>(
  (ref) => RestoreSession(ref.watch(authRepositoryProvider)),
);
final logoutProvider = Provider<Logout>(
  (ref) => Logout(ref.watch(authRepositoryProvider)),
);
final requestPasswordOtpProvider = Provider<RequestPasswordOtp>(
  (ref) => RequestPasswordOtp(ref.watch(authRepositoryProvider)),
);
final verifyPasswordOtpProvider = Provider<VerifyPasswordOtp>(
  (ref) => VerifyPasswordOtp(ref.watch(authRepositoryProvider)),
);
final resetPasswordProvider = Provider<ResetPassword>(
  (ref) => ResetPassword(ref.watch(authRepositoryProvider)),
);
final submitOnboardingProvider = Provider<SubmitOnboarding>(
  (ref) => SubmitOnboarding(ref.watch(authRepositoryProvider)),
);
final refreshProfileProvider = Provider<RefreshProfile>(
  (ref) => RefreshProfile(ref.watch(authRepositoryProvider)),
);
final updateProfileProvider = Provider<UpdateProfile>(
  (ref) => UpdateProfile(ref.watch(authRepositoryProvider)),
);
final changePasswordProvider = Provider<ChangePassword>(
  (ref) => ChangePassword(ref.watch(authRepositoryProvider)),
);
final getSessionsProvider = Provider<GetSessions>(
  (ref) => GetSessions(ref.watch(authRepositoryProvider)),
);
final revokeSessionProvider = Provider<RevokeSession>(
  (ref) => RevokeSession(ref.watch(authRepositoryProvider)),
);

// ---------------------------------------------------------------- Controller
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(
    loginWithEmail: ref.watch(loginWithEmailProvider),
    register: ref.watch(registerProvider),
    loginWithGoogle: ref.watch(loginWithGoogleProvider),
    restoreSession: ref.watch(restoreSessionProvider),
    logout: ref.watch(logoutProvider),
    requestPasswordOtp: ref.watch(requestPasswordOtpProvider),
    verifyPasswordOtp: ref.watch(verifyPasswordOtpProvider),
    resetPassword: ref.watch(resetPasswordProvider),
    submitOnboarding: ref.watch(submitOnboardingProvider),
    refreshProfile: ref.watch(refreshProfileProvider),
    updateProfile: ref.watch(updateProfileProvider),
    changePassword: ref.watch(changePasswordProvider),
    onAuthChanged: ref.read(routerRefreshProvider).refresh,
  );

  // Sesi habis total (refresh token ditolak) -> paksa logout.
  ref.listen<int>(sessionExpiredProvider, (previous, next) {
    if (previous != next) controller.onSessionExpired();
  });

  return controller;
});

/// Daftar sesi login aktif.
final sessionsProvider = FutureProvider.autoDispose<List<DeviceSession>>(
  (ref) async {
    final result = await ref.watch(getSessionsProvider)();
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);
