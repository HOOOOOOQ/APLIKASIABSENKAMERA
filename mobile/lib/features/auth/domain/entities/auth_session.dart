import 'user.dart';

/// Pasangan token JWT.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    this.expiresInSeconds = 900,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresInSeconds;
}

/// Hasil login/register: profil pengguna + token.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.tokens,
    this.isNewUser = false,
  });

  final User user;
  final AuthTokens tokens;
  final bool isNewUser;
}

/// Sesi login aktif pada sebuah perangkat.
class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.lastActiveAt,
    required this.createdAt,
    this.ipAddress,
    this.isCurrent = false,
  });

  final String id;
  final String deviceName;
  final String platform;
  final String? ipAddress;
  final DateTime lastActiveAt;
  final DateTime createdAt;
  final bool isCurrent;
}

/// Data yang dikirim saat onboarding akun baru.
class OnboardingInput {
  const OnboardingInput({
    required this.requestedRole,
    this.nis,
    this.nip,
    this.classId,
    this.phone,
    this.childNis,
  });

  final UserRole requestedRole;
  final String? nis;
  final String? nip;
  final String? classId;
  final String? phone;
  final String? childNis;

  Map<String, dynamic> toJson() => {
        'requestedRole': requestedRole.value,
        if (nis != null && nis!.isNotEmpty) 'nis': nis,
        if (nip != null && nip!.isNotEmpty) 'nip': nip,
        if (classId != null && classId!.isNotEmpty) 'classId': classId,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        if (childNis != null && childNis!.isNotEmpty) 'childNis': childNis,
      };
}
