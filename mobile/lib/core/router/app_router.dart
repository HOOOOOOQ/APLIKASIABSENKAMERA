import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/account_setup_page.dart';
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
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordPage(),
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
        builder: (_, __) => const AccountSetupPage(),
      ),
      GoRoute(
        path: '/pending-verification',
        builder: (_, __) => const PendingVerificationPage(),
      ),
      GoRoute(path: '/lock', builder: (_, __) => const LockPage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
      GoRoute(path: '/sessions', builder: (_, __) => const SessionsPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, __) => const HomePage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (_, __) => const SchedulePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/chat', builder: (_, __) => const ChatPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, __) => const ProfilePage(),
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
    return stale ? '/' : null;
  }

  return location.startsWith(home) ? null : home;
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
