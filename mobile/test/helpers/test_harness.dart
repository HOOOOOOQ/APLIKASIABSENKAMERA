import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/error/result.dart';
import 'package:smart_absen/core/l10n/app_localizations.dart';
import 'package:smart_absen/core/theme/app_theme.dart';
import 'package:smart_absen/features/auth/domain/entities/auth_session.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_absen/features/auth/domain/usecases/auth_usecases.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_controller.dart';
import 'package:smart_absen/features/settings/presentation/providers/settings_providers.dart';

Widget _materialApp({
  required Widget child,
  required Locale locale,
  required ThemeMode themeMode,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: child,
  );
}

/// Membungkus widget dengan ProviderScope + MaterialApp + lokalisasi.
Widget buildTestApp({
  required Widget child,
  List<Override> overrides = const [],
  Locale locale = const Locale('id'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return ProviderScope(
    overrides: overrides,
    child: _materialApp(child: child, locale: locale, themeMode: themeMode),
  );
}

/// seperti [buildTestApp], tetapi bahasa & tema mengikuti provider pengaturan
/// (dipakai untuk menguji pergantian bahasa/tema dari halaman Pengaturan).
Widget buildSettingsTestApp({
  required Widget child,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides,
    child: Consumer(
      builder: (context, ref, _) => _materialApp(
        child: child,
        locale: ref.watch(localeProvider),
        themeMode: ref.watch(themeModeProvider),
      ),
    ),
  );
}

/// Dipanggil di akhir setiap `testWidgets`:
/// - menyelesaikan timer tertunda (toast 3 dtk, onomatopoeia 1,5 dtk), dan
/// - mengosongkan pohon widget supaya `AnimationController` yang berulang
///   (shimmer, maskot, progress indicator) dibersihkan sebelum test berakhir.
Future<void> finishTestApp(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// Mengatur ukuran layar ponsel. Viewport default test (800x600) terlalu
/// pendek untuk halaman formulir, sehingga tombol di bagian bawah tidak
/// terkena hit test.
void usePhoneViewport(
  WidgetTester tester, {
  Size size = const Size(412, 915),
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const testTokens = AuthTokens(
  accessToken: 'access-token',
  refreshToken: 'refresh-token',
);

User buildUser({
  String id = 'u1',
  String name = 'Budi Santoso',
  String email = 'budi@sekolah.sch.id',
  UserRole role = UserRole.siswa,
  AccountStatus status = AccountStatus.active,
  bool needsOnboarding = false,
}) {
  return User(
    id: id,
    name: name,
    email: email,
    role: role,
    status: status,
    needsOnboarding: needsOnboarding,
  );
}

AuthSession buildSession({User? user, bool isNewUser = false}) => AuthSession(
      user: user ?? buildUser(),
      tokens: testTokens,
      isNewUser: isNewUser,
    );

/// Repository palsu yang selalu mengembalikan [failure] (bila diisi).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.session, this.failure});

  AuthSession? session;
  Failure? failure;
  int loginCalls = 0;
  int logoutCalls = 0;
  bool logoutAllDevices = false;

  @override
  Future<Result<AuthSession>> loginWithEmail({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    return _sessionResult();
  }

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      _sessionResult();

  @override
  Future<Result<AuthSession>> loginWithGoogle() async => _sessionResult();

  @override
  Future<Result<AuthSession?>> restoreSession() async {
    if (failure != null) return FailureResult(failure!);
    return Success(session);
  }

  @override
  Future<Result<void>> logout({bool allDevices = false}) async {
    logoutCalls++;
    logoutAllDevices = allDevices;
    return const Success(null);
  }

  @override
  Future<Result<String?>> requestPasswordOtp(String email) async =>
      const Success(null);

  @override
  Future<Result<String>> verifyPasswordOtp({
    required String email,
    required String otp,
  }) async =>
      const Success('reset-token');

  @override
  Future<Result<void>> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async =>
      const Success(null);

  @override
  Future<Result<User>> submitOnboarding(OnboardingInput input) async =>
      Success(buildUser(needsOnboarding: false, status: AccountStatus.pending));

  @override
  Future<Result<User>> refreshProfile() async =>
      Success(session?.user ?? buildUser());

  @override
  Future<Result<List<DeviceSession>>> getSessions() async => const Success([]);

  @override
  Future<Result<void>> revokeSession(String sessionId) async =>
      const Success(null);

  Result<AuthSession> _sessionResult() {
    if (failure != null) return FailureResult(failure!);
    return Success(session ?? buildSession());
  }
}

/// Controller asli dengan use case yang mengarah ke repository palsu.
AuthController buildTestController(
  AuthRepository repository, {
  void Function()? onAuthChanged,
}) {
  return AuthController(
    loginWithEmail: LoginWithEmail(repository),
    register: Register(repository),
    loginWithGoogle: LoginWithGoogle(repository),
    restoreSession: RestoreSession(repository),
    logout: Logout(repository),
    requestPasswordOtp: RequestPasswordOtp(repository),
    verifyPasswordOtp: VerifyPasswordOtp(repository),
    resetPassword: ResetPassword(repository),
    submitOnboarding: SubmitOnboarding(repository),
    refreshProfile: RefreshProfile(repository),
    onAuthChanged: onAuthChanged ?? () {},
    minimumSplashDuration: Duration.zero,
  );
}
