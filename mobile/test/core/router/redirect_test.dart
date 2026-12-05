import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/router/app_router.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_state.dart';
import 'package:smart_absen/features/lock/presentation/providers/app_lock_controller.dart';

import '../../helpers/test_harness.dart';

void main() {
  const unlocked = AppLockState();
  const locked = AppLockState(enabled: true, isLocked: true);

  AuthState stateFor(User? user) =>
      AuthState(status: AuthState.statusForUser(user), user: user);

  group('AuthState.statusForUser', () {
    test('menurunkan status dari data pengguna', () {
      expect(AuthState.statusForUser(null), AuthStatus.unauthenticated);
      expect(
        AuthState.statusForUser(buildUser(needsOnboarding: true)),
        AuthStatus.needsOnboarding,
      );
      expect(
        AuthState.statusForUser(buildUser(status: AccountStatus.pending)),
        AuthStatus.pendingVerification,
      );
      expect(
        AuthState.statusForUser(buildUser(status: AccountStatus.rejected)),
        AuthStatus.rejected,
      );
      expect(
        AuthState.statusForUser(buildUser()),
        AuthStatus.authenticated,
      );
      expect(
        AuthState.statusForUser(buildUser(status: AccountStatus.suspended)),
        AuthStatus.unauthenticated,
      );
    });
  });

  group('resolveRedirect', () {
    test('menahan di splash selama sesi belum diketahui', () {
      const auth = AuthState.unknown();
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/login',
        ),
        '/splash',
      );
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/splash',
        ),
        isNull,
      );
    });

    test('mengarahkan ke lock saat aplikasi terkunci', () {
      final auth = stateFor(buildUser());
      expect(
        resolveRedirect(
          auth: auth,
          lock: locked,
          hasSeenOnboarding: true,
          location: '/',
        ),
        '/lock',
      );
      expect(
        resolveRedirect(
          auth: auth,
          lock: locked,
          hasSeenOnboarding: true,
          location: '/lock',
        ),
        isNull,
      );
      // Setelah terbuka, location /lock dikembalikan ke beranda.
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/lock',
        ),
        '/',
      );
    });

    test('onboarding hanya tampil sebelum pernah dilihat', () {
      final auth = stateFor(null);
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: false,
          location: '/login',
        ),
        '/onboarding',
      );
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/onboarding',
        ),
        '/login',
      );
    });

    test('pengguna belum login hanya boleh di rute auth', () {
      final auth = stateFor(null);
      for (final route in ['/login', '/register', '/forgot-password']) {
        expect(
          resolveRedirect(
            auth: auth,
            lock: unlocked,
            hasSeenOnboarding: true,
            location: route,
          ),
          isNull,
          reason: route,
        );
      }
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/profile',
        ),
        '/login',
      );
    });

    test('tahap verifikasi mengarah ke halaman yang sesuai', () {
      final onboarding = stateFor(buildUser(needsOnboarding: true));
      expect(
        resolveRedirect(
          auth: onboarding,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/login',
        ),
        '/account-setup',
      );
      expect(
        resolveRedirect(
          auth: onboarding,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/account-setup',
        ),
        isNull,
      );

      final pending = stateFor(buildUser(status: AccountStatus.pending));
      expect(
        resolveRedirect(
          auth: pending,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/',
        ),
        '/pending-verification',
      );
    });

    test('pengguna aktif bebas menjelajah halaman utama', () {
      final auth = stateFor(buildUser());
      for (final route in ['/', '/schedule', '/chat', '/profile', '/settings']) {
        expect(
          resolveRedirect(
            auth: auth,
            lock: unlocked,
            hasSeenOnboarding: true,
            location: route,
          ),
          isNull,
          reason: route,
        );
      }
      expect(
        resolveRedirect(
          auth: auth,
          lock: unlocked,
          hasSeenOnboarding: true,
          location: '/pending-verification',
        ),
        '/',
      );
    });

    test('halaman admin hanya untuk role dengan permission', () {
      String? redirectFor(User user, String location) => resolveRedirect(
            auth: stateFor(user),
            lock: unlocked,
            hasSeenOnboarding: true,
            location: location,
          );

      final siswa = buildUser();
      final guru = buildUser(role: UserRole.guruMapel);
      final tu = buildUser(role: UserRole.stafTu);
      final admin = buildUser(role: UserRole.superAdmin);

      // Siswa tidak boleh membuka halaman admin sama sekali.
      expect(redirectFor(siswa, '/admin'), '/');
      expect(redirectFor(siswa, '/admin/users'), '/');
      expect(redirectFor(siswa, '/admin/reports'), '/');

      // Guru mapel hanya boleh membuka laporan.
      expect(redirectFor(guru, '/admin'), isNull);
      expect(redirectFor(guru, '/admin/reports'), isNull);
      expect(redirectFor(guru, '/admin/users'), '/');
      expect(redirectFor(guru, '/admin/audit-logs'), '/');

      // Staf TU boleh pengguna & laporan, tetapi bukan audit log.
      expect(redirectFor(tu, '/admin/users'), isNull);
      expect(redirectFor(tu, '/admin/audit-logs'), '/');

      // Super admin boleh semuanya.
      expect(redirectFor(admin, '/admin'), isNull);
      expect(redirectFor(admin, '/admin/users'), isNull);
      expect(redirectFor(admin, '/admin/reports'), isNull);
      expect(redirectFor(admin, '/admin/audit-logs'), isNull);
    });

    test('canAccessAdminLocation memeriksa permission per rute', () {
      expect(canAccessAdminLocation(UserRole.siswa, '/admin'), isFalse);
      expect(canAccessAdminLocation(UserRole.superAdmin, '/admin'), isTrue);
      expect(
        canAccessAdminLocation(UserRole.waliKelas, '/admin/users'),
        isTrue,
      );
      expect(
        canAccessAdminLocation(UserRole.waliKelas, '/admin/audit-logs'),
        isFalse,
      );
      expect(
        canAccessAdminLocation(UserRole.kepalaSekolah, '/admin/audit-logs'),
        isTrue,
      );
    });
  });
}
