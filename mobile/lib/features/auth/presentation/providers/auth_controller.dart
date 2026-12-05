import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_state.dart';

/// Hasil permintaan OTP: failure (bila gagal) + OTP debug (bila server mengizinkan).
typedef OtpRequestResult = ({Failure? failure, String? debugOtp});

/// Hasil verifikasi OTP: failure (bila gagal) + reset token.
typedef OtpVerifyResult = ({Failure? failure, String? resetToken});

/// Hasil ganti kata sandi: failure (bila gagal) + jumlah sesi lain yang dicabut.
typedef PasswordChangeResult = ({Failure? failure, int revokedSessions});

/// Controller autentikasi — satu-satunya tempat yang mengubah [AuthState].
class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required LoginWithEmail loginWithEmail,
    required Register register,
    required LoginWithGoogle loginWithGoogle,
    required RestoreSession restoreSession,
    required Logout logout,
    required RequestPasswordOtp requestPasswordOtp,
    required VerifyPasswordOtp verifyPasswordOtp,
    required ResetPassword resetPassword,
    required SubmitOnboarding submitOnboarding,
    required RefreshProfile refreshProfile,
    required UpdateProfile updateProfile,
    required ChangePassword changePassword,
    required void Function() onAuthChanged,
    Duration minimumSplashDuration = const Duration(milliseconds: 1600),
  })  : _loginWithEmail = loginWithEmail,
        _register = register,
        _loginWithGoogle = loginWithGoogle,
        _restoreSession = restoreSession,
        _logout = logout,
        _requestPasswordOtp = requestPasswordOtp,
        _verifyPasswordOtp = verifyPasswordOtp,
        _resetPassword = resetPassword,
        _submitOnboarding = submitOnboarding,
        _refreshProfile = refreshProfile,
        _updateProfile = updateProfile,
        _changePassword = changePassword,
        _onAuthChanged = onAuthChanged,
        _minimumSplashDuration = minimumSplashDuration,
        super(const AuthState.unknown());

  final LoginWithEmail _loginWithEmail;
  final Register _register;
  final LoginWithGoogle _loginWithGoogle;
  final RestoreSession _restoreSession;
  final Logout _logout;
  final RequestPasswordOtp _requestPasswordOtp;
  final VerifyPasswordOtp _verifyPasswordOtp;
  final ResetPassword _resetPassword;
  final SubmitOnboarding _submitOnboarding;
  final RefreshProfile _refreshProfile;
  final UpdateProfile _updateProfile;
  final ChangePassword _changePassword;
  final void Function() _onAuthChanged;
  final Duration _minimumSplashDuration;

  /// Memulihkan sesi saat aplikasi dibuka. Menahan splash minimal beberapa
  /// saat supaya animasi tidak terpotong.
  Future<void> bootstrap() async {
    final stopwatch = Stopwatch()..start();
    final result = await _restoreSession();
    final remaining = _minimumSplashDuration - stopwatch.elapsed;
    if (remaining > Duration.zero) await Future<void>.delayed(remaining);

    switch (result) {
      case Success(:final data):
        _setUser(data?.user);
      case FailureResult():
        // Gagal total (mis. server mati & tidak ada cache) — tampilkan login.
        _setUser(null);
    }
  }

  Future<Failure?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _setSubmitting(true);
    final result = await _loginWithEmail(email: email, password: password);
    return _handleSession(result);
  }

  Future<Failure?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setSubmitting(true);
    final result = await _register(
      name: name,
      email: email,
      password: password,
    );
    return _handleSession(result);
  }

  /// Mengembalikan `null` bila berhasil **atau** pengguna membatalkan dialog.
  Future<Failure?> loginWithGoogle() async {
    _setSubmitting(true);
    final result = await _loginWithGoogle();
    final failure = _handleSession(result);
    if (failure is GoogleFailure && failure.code == 'GOOGLE_CANCELLED') {
      return null;
    }
    return failure;
  }

  Future<Failure?> logout({bool allDevices = false}) async {
    _setSubmitting(true);
    await _logout(allDevices: allDevices);
    _setUser(null);
    return null;
  }

  /// Dipanggil interceptor ketika access & refresh token sudah tidak valid.
  Future<void> onSessionExpired() async {
    await _logout();
    _setUser(null);
  }

  Future<OtpRequestResult> requestPasswordOtp(String email) async {
    _setSubmitting(true);
    final result = await _requestPasswordOtp(email);
    _setSubmitting(false);
    return switch (result) {
      Success(:final data) => (failure: null, debugOtp: data),
      FailureResult(:final failure) => (failure: failure, debugOtp: null),
    };
  }

  Future<OtpVerifyResult> verifyPasswordOtp({
    required String email,
    required String otp,
  }) async {
    _setSubmitting(true);
    final result = await _verifyPasswordOtp(email: email, otp: otp);
    _setSubmitting(false);
    return switch (result) {
      Success(:final data) => (failure: null, resetToken: data),
      FailureResult(:final failure) => (failure: failure, resetToken: null),
    };
  }

  Future<Failure?> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    _setSubmitting(true);
    final result = await _resetPassword(
      resetToken: resetToken,
      newPassword: newPassword,
    );
    _setSubmitting(false);
    return result.failureOrNull;
  }

  Future<Failure?> submitOnboarding(OnboardingInput input) async {
    _setSubmitting(true);
    final result = await _submitOnboarding(input);
    switch (result) {
      case Success(:final data):
        _setUser(data);
        return null;
      case FailureResult(:final failure):
        _setSubmitting(false);
        return failure;
    }
  }

  Future<Failure?> refreshProfile() async {
    final result = await _refreshProfile();
    switch (result) {
      case Success(:final data):
        _setUser(data);
        return null;
      case FailureResult(:final failure):
        return failure;
    }
  }

  /// Menyimpan perubahan profil sendiri. Mengembalikan failure bila gagal.
  Future<Failure?> updateProfile(ProfileInput input) async {
    _setSubmitting(true);
    final result = await _updateProfile(input);
    switch (result) {
      case Success(:final data):
        _setUser(data);
        return null;
      case FailureResult(:final failure):
        _setSubmitting(false);
        return failure;
    }
  }

  /// Mengganti kata sandi sendiri. Mengembalikan jumlah sesi lain yang dicabut.
  Future<PasswordChangeResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _setSubmitting(true);
    final result = await _changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    _setSubmitting(false);
    return switch (result) {
      Success(:final data) => (failure: null, revokedSessions: data),
      FailureResult(:final failure) => (failure: failure, revokedSessions: 0),
    };
  }

  Failure? _handleSession(Result<AuthSession> result) {
    switch (result) {
      case Success(:final data):
        _setUser(data.user);
        return null;
      case FailureResult(:final failure):
        _setSubmitting(false);
        return failure;
    }
  }

  void _setUser(User? user) {
    state = AuthState(
      status: AuthState.statusForUser(user),
      user: user,
    );
    _onAuthChanged();
  }

  void _setSubmitting(bool value) {
    if (state.isSubmitting == value) return;
    state = state.copyWith(isSubmitting: value);
  }
}
