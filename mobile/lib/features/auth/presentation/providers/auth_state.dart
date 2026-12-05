import 'package:flutter/foundation.dart';

import '../../domain/entities/user.dart';

/// Status alur autentikasi — dipakai router untuk memutuskan halaman.
enum AuthStatus {
  /// Sedang memeriksa sesi tersimpan (splash).
  unknown,

  /// Belum login.
  unauthenticated,

  /// Sudah login tetapi belum melengkapi data akun.
  needsOnboarding,

  /// Menunggu verifikasi admin.
  pendingVerification,

  /// Pengajuan akun ditolak.
  rejected,

  /// Aktif dan boleh memakai aplikasi.
  authenticated,
}

@immutable
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
  });

  const AuthState.unknown() : this(status: AuthStatus.unknown);

  final AuthStatus status;
  final User? user;
  final bool isSubmitting;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool? isSubmitting,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  /// Menurunkan status autentikasi dari data pengguna.
  static AuthStatus statusForUser(User? user) {
    if (user == null) return AuthStatus.unauthenticated;
    if (user.needsOnboarding) return AuthStatus.needsOnboarding;
    return switch (user.status) {
      AccountStatus.active => AuthStatus.authenticated,
      AccountStatus.pending => AuthStatus.pendingVerification,
      AccountStatus.rejected => AuthStatus.rejected,
      AccountStatus.suspended => AuthStatus.unauthenticated,
    };
  }
}
