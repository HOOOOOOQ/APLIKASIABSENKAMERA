import '../../../../core/error/result.dart';
import '../entities/auth_session.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

/// Use case: login dengan email & password.
class LoginWithEmail {
  const LoginWithEmail(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call({
    required String email,
    required String password,
  }) =>
      _repository.loginWithEmail(email: email, password: password);
}

/// Use case: registrasi akun baru.
class Register {
  const Register(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call({
    required String name,
    required String email,
    required String password,
  }) =>
      _repository.register(name: name, email: email, password: password);
}

/// Use case: login dengan Google.
class LoginWithGoogle {
  const LoginWithGoogle(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call() => _repository.loginWithGoogle();
}

/// Use case: memulihkan sesi tersimpan saat aplikasi dibuka.
class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession?>> call() => _repository.restoreSession();
}

/// Use case: logout (perangkat ini atau semua perangkat).
class Logout {
  const Logout(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({bool allDevices = false}) =>
      _repository.logout(allDevices: allDevices);
}

/// Use case: meminta kode OTP lupa password.
class RequestPasswordOtp {
  const RequestPasswordOtp(this._repository);

  final AuthRepository _repository;

  Future<Result<String?>> call(String email) =>
      _repository.requestPasswordOtp(email);
}

/// Use case: verifikasi OTP -> reset token.
class VerifyPasswordOtp {
  const VerifyPasswordOtp(this._repository);

  final AuthRepository _repository;

  Future<Result<String>> call({required String email, required String otp}) =>
      _repository.verifyPasswordOtp(email: email, otp: otp);
}

/// Use case: menyimpan kata sandi baru.
class ResetPassword {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({
    required String resetToken,
    required String newPassword,
  }) =>
      _repository.resetPassword(
        resetToken: resetToken,
        newPassword: newPassword,
      );
}

/// Use case: kirim data onboarding akun.
class SubmitOnboarding {
  const SubmitOnboarding(this._repository);

  final AuthRepository _repository;

  Future<Result<User>> call(OnboardingInput input) =>
      _repository.submitOnboarding(input);
}

/// Use case: ambil profil terbaru dari server.
class RefreshProfile {
  const RefreshProfile(this._repository);

  final AuthRepository _repository;

  Future<Result<User>> call() => _repository.refreshProfile();
}

/// Use case: simpan perubahan profil sendiri.
class UpdateProfile {
  const UpdateProfile(this._repository);

  final AuthRepository _repository;

  Future<Result<User>> call(ProfileInput input) =>
      _repository.updateProfile(input);
}

/// Use case: ganti kata sandi sendiri.
class ChangePassword {
  const ChangePassword(this._repository);

  final AuthRepository _repository;

  Future<Result<int>> call({
    required String currentPassword,
    required String newPassword,
  }) =>
      _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
}

/// Use case: daftar sesi login aktif.
class GetSessions {
  const GetSessions(this._repository);

  final AuthRepository _repository;

  Future<Result<List<DeviceSession>>> call() => _repository.getSessions();
}

/// Use case: cabut satu sesi login.
class RevokeSession {
  const RevokeSession(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call(String sessionId) =>
      _repository.revokeSession(sessionId);
}
