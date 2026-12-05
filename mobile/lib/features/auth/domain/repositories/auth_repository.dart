import '../../../../core/error/result.dart';
import '../entities/auth_session.dart';
import '../entities/user.dart';

/// Kontrak repository autentikasi (domain).
abstract class AuthRepository {
  Future<Result<AuthSession>> loginWithEmail({
    required String email,
    required String password,
  });

  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  });

  /// Login Google: ambil idToken dari SDK lalu verifikasi di backend.
  Future<Result<AuthSession>> loginWithGoogle();

  /// Memulihkan sesi dari token tersimpan. Mengembalikan `null` bila belum login.
  Future<Result<AuthSession?>> restoreSession();

  Future<Result<void>> logout({bool allDevices = false});

  /// Mengirim OTP ke email. Mengembalikan OTP debug bila server mengizinkan.
  Future<Result<String?>> requestPasswordOtp(String email);

  /// Memverifikasi OTP dan mengembalikan reset token.
  Future<Result<String>> verifyPasswordOtp({
    required String email,
    required String otp,
  });

  Future<Result<void>> resetPassword({
    required String resetToken,
    required String newPassword,
  });

  Future<Result<User>> submitOnboarding(OnboardingInput input);

  Future<Result<User>> refreshProfile();

  Future<Result<List<DeviceSession>>> getSessions();

  Future<Result<void>> revokeSession(String sessionId);
}
