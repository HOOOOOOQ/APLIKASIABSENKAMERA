import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/domain/permissions.dart';
import '../../features/admin/presentation/pages/admin_hub_page.dart';
import '../../features/admin/presentation/pages/audit_log_page.dart';
import '../../features/admin/presentation/pages/report_page.dart';
import '../../features/admin/presentation/pages/user_list_page.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/presentation/pages/account_setup_page.dart';
import '../../features/auth/presentation/pages/change_password_page.dart';
import '../../features/auth/presentation/pages/edit_profile_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/pending_verification_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/sessions_page.dart';
import '../../features/auth/presentation/pages/verify_otp_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/auth_state.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/home_shell.dart';
import '../../features/home/presentation/pages/placeholder_pages.dart';
import '../../features/home/presentation/pages/profile_page.dart';
import '../../features/lock/presentation/pages/lock_page.dart';
import '../../features/lock/presentation/providers/app_lock_controller.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/pages/splash_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../l10n/app_localizations.dart';
import '../storage/local_storage.dart';
import '../widgets/app_overlay.dart';
import '../widgets/glass_scaffold.dart';
import '../widgets/manga_empty_state.dart';
import 'router_refresh.dart';

/// Rute yang boleh diakses tanpa login.
const _authRoutes = {
  '/login',
  '/register',
  '/forgot-password',
  '/verify-otp',
  '/reset-password',
};

/// GoRouter dengan guard berbasis status autentikasi & kunci aplikasi.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: kDebugMode,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final lock = ref.read(appLockControllerProvider);
      final storage = ref.read(localStorageProvider);
      return resolveRedirect(
        auth: auth,
        lock: lock,
        hasSeenOnboarding: storage.hasSeenOnboarding,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingPage(),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/verify-otp',
        builder: (_, state) =>
            VerifyOtpPage(email: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) =>
            ResetPasswordPage(resetToken: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/account-setup',
        builder: (_, _) => const AccountSetupPage(),
      ),
      GoRoute(
        path: '/pending-verification',
        builder: (_, _) => const PendingVerificationPage(),
      ),
      GoRoute(path: '/lock', builder: (_, _) => const LockPage()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(path: '/sessions', builder: (_, _) => const SessionsPage()),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => const EditProfilePage(),
      ),
      GoRoute(
        path: '/profile/password',
        builder: (_, _) => const ChangePasswordPage(),
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminHubPage()),
      GoRoute(path: '/admin/users', builder: (_, _) => const UserListPage()),
      GoRoute(path: '/admin/reports', builder: (_, _) => const ReportPage()),
      GoRoute(
        path: '/admin/audit-logs',
        builder: (_, _) => const AuditLogPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (_, _) => const SchedulePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/chat', builder: (_, _) => const ChatPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => GlassScaffold(
      body: MangaEmptyState(
        title: AppLocalizations.of(context).pageNotFound,
        message: state.error?.toString() ?? '',
      ),
    ),
  );
});

/// Logika guard navigasi (dipisah supaya bisa diuji tanpa GoRouter).
String? resolveRedirect({
  required AuthState auth,
  required AppLockState lock,
  required bool hasSeenOnboarding,
  required String location,
}) {
  // 1. Sedang memulihkan sesi.
  if (auth.status == AuthStatus.unknown) {
    return location == '/splash' ? null : '/splash';
  }

  // 2. Kunci aplikasi.
  if (lock.isLocked) {
    return location == '/lock' ? null : '/lock';
  }
  if (location == '/lock') {
    return _afterIntermediate(auth);
  }

  // 3. Onboarding pertama kali.
  if (!hasSeenOnboarding) {
    return location == '/onboarding' ? null : '/onboarding';
  }
  if (location == '/onboarding') {
    return _afterIntermediate(auth);
  }

  // 4. Belum login.
  if (auth.status == AuthStatus.unauthenticated) {
    return _authRoutes.contains(location) ? null : '/login';
  }

  // 5. Sudah login: arahkan sesuai tahap verifikasi.
  final home = homeFor(auth);
  if (location == '/splash' || _authRoutes.contains(location)) return home;

  if (auth.status == AuthStatus.authenticated) {
    final stale = location == '/account-setup' ||
        location == '/pending-verification';
    if (stale) return '/';

    // Halaman admin hanya untuk role dengan permission yang sesuai.
    if (location == '/admin' || location.startsWith('/admin/')) {
      final user = auth.user;
      if (user == null || !canAccessAdminLocation(user.role, location)) {
        return '/';
      }
    }
    return null;
  }

  return location.startsWith(home) ? null : home;
}

/// Apakah [role] boleh membuka halaman admin pada [location]?
bool canAccessAdminLocation(UserRole role, String location) {
  if (location == '/admin' || location == '/admin/') {
    return AdminAccess.canOpen(role);
  }
  if (location.startsWith('/admin/users')) {
    return RolePermissions.has(role, Permission.usersRead);
  }
  if (location.startsWith('/admin/reports')) {
    return RolePermissions.hasAny(
      role,
      const <String>[Permission.reportsAll, Permission.reportsClass],
    );
  }
  if (location.startsWith('/admin/audit-logs')) {
    return RolePermissions.has(role, Permission.auditRead);
  }
  return AdminAccess.canOpen(role);
}

/// Halaman utama sesuai status autentikasi.
String homeFor(AuthState auth) => switch (auth.status) {
      AuthStatus.needsOnboarding => '/account-setup',
      AuthStatus.pendingVerification ||
      AuthStatus.rejected =>
        '/pending-verification',
      _ => '/',
    };

/// Tujuan setelah meninggalkan halaman antara (kunci / onboarding).
String _afterIntermediate(AuthState auth) =>
    auth.status == AuthStatus.unauthenticated ? '/login' : homeFor(auth);
