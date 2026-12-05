import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/error/result.dart';
import 'package:smart_absen/core/l10n/app_localizations.dart';
import 'package:smart_absen/core/platform/file_gateway.dart';
import 'package:smart_absen/core/theme/app_theme.dart';
import 'package:smart_absen/features/admin/domain/entities/attendance_report.dart';
import 'package:smart_absen/features/admin/domain/entities/audit_log.dart';
import 'package:smart_absen/features/admin/domain/entities/dashboard_summary.dart';
import 'package:smart_absen/features/admin/domain/entities/export_file.dart';
import 'package:smart_absen/features/admin/domain/entities/import_summary.dart';
import 'package:smart_absen/features/admin/domain/entities/paginated.dart';
import 'package:smart_absen/features/admin/domain/entities/user_status_action.dart';
import 'package:smart_absen/features/admin/domain/repositories/admin_repository.dart';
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
  UserRole? requestedRole,
  AccountStatus status = AccountStatus.active,
  bool needsOnboarding = false,
  String? nis,
  String? classId,
  String? className,
  String? phone,
  DateTime? createdAt,
}) {
  return User(
    id: id,
    name: name,
    email: email,
    role: role,
    requestedRole: requestedRole,
    status: status,
    needsOnboarding: needsOnboarding,
    nis: nis,
    classId: classId,
    className: className,
    phone: phone,
    createdAt: createdAt,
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

  /// Failure khusus untuk operasi profil (edit profil / ganti kata sandi).
  Failure? profileFailure;
  ProfileInput? lastProfileInput;
  int changePasswordCalls = 0;
  int revokedSessions = 0;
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
  Future<Result<User>> updateProfile(ProfileInput input) async {
    lastProfileInput = input;
    final error = profileFailure;
    if (error != null) return FailureResult(error);
    return Success(
      (session?.user ?? buildUser()).copyWith(
        name: input.name,
        phone: input.phone,
        bio: input.bio,
        birthDate: input.birthDate,
        address: input.address,
        avatarUrl: input.avatarUrl,
      ),
    );
  }

  @override
  Future<Result<int>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalls++;
    final error = profileFailure;
    if (error != null) return FailureResult(error);
    return Success(revokedSessions);
  }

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
    updateProfile: UpdateProfile(repository),
    changePassword: ChangePassword(repository),
    onAuthChanged: onAuthChanged ?? () {},
    minimumSplashDuration: Duration.zero,
  );
}

/// Controller yang sudah "login" sebagai [user] (lewat bootstrap).
Future<AuthController> buildLoggedInController(
  FakeAuthRepository repository,
  User user,
) async {
  repository.session = buildSession(user: user);
  final controller = buildTestController(repository);
  await controller.bootstrap();
  return controller;
}

/// Catatan pemanggilan perubahan status akun.
typedef StatusChangeCall = ({
  String id,
  UserStatusAction action,
  String? reason,
  UserRole? role,
  String? classId,
});

/// Repository admin palsu untuk menguji halaman admin.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({
    List<User>? users,
    List<AuditLog>? auditLogs,
    List<String>? auditActions,
    this.report,
    this.dashboard,
    this.failure,
  })  : users = users ?? <User>[],
        auditLogs = auditLogs ?? <AuditLog>[],
        auditActions = auditActions ?? <String>[];

  List<User> users;
  List<AuditLog> auditLogs;
  List<String> auditActions;
  AttendanceReport? report;
  DashboardSummary? dashboard;
  Failure? failure;

  final List<StatusChangeCall> statusChanges = <StatusChangeCall>[];
  int getUsersCalls = 0;
  String? lastStatus;
  String? lastSearch;

  @override
  Future<Result<Paginated<User>>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  }) async {
    getUsersCalls++;
    lastStatus = status;
    lastSearch = search;
    final error = failure;
    if (error != null) return FailureResult(error);

    var items = users;
    if (status != null) {
      items = items.where((user) => user.status.value == status).toList();
    }
    if (role != null) {
      items = items.where((user) => user.role.value == role).toList();
    }
    if (search != null && search.isNotEmpty) {
      final keyword = search.toLowerCase();
      items = items
          .where(
            (user) =>
                user.name.toLowerCase().contains(keyword) ||
                user.email.toLowerCase().contains(keyword),
          )
          .toList();
    }
    return Success(
      Paginated<User>(
        items: items,
        page: page,
        limit: limit,
        total: items.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Result<User>> getUser(String id) async {
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(users.firstWhere((user) => user.id == id));
  }

  @override
  Future<Result<User>> changeUserStatus(
    String id, {
    required UserStatusAction action,
    String? reason,
    UserRole? role,
    String? classId,
    String? title,
  }) async {
    statusChanges.add(
      (
        id: id,
        action: action,
        reason: reason,
        role: role,
        classId: classId,
      ),
    );
    final error = failure;
    if (error != null) return FailureResult(error);

    final index = users.indexWhere((user) => user.id == id);
    if (index < 0) {
      return FailureResult(const ServerFailure('Pengguna tidak ditemukan'));
    }
    final current = users[index];
    final updated = current.copyWith(
      status: switch (action) {
        UserStatusAction.approve || UserStatusAction.activate =>
          AccountStatus.active,
        UserStatusAction.reject => AccountStatus.rejected,
        UserStatusAction.suspend => AccountStatus.suspended,
      },
      role: role ?? current.role,
      rejectionReason: reason,
    );
    users = <User>[...users]..[index] = updated;
    return Success(updated);
  }

  @override
  Future<Result<Paginated<AuditLog>>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  }) async {
    final error = failure;
    if (error != null) return FailureResult(error);
    final items = action == null
        ? auditLogs
        : auditLogs.where((log) => log.action == action).toList();
    return Success(
      Paginated<AuditLog>(
        items: items,
        page: page,
        limit: limit,
        total: items.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Result<List<String>>> getAuditActions() async {
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(auditActions);
  }

  @override
  Future<Result<AttendanceReport>> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  }) async {
    final error = failure;
    if (error != null) return FailureResult(error);
    final data = report;
    if (data == null) {
      return FailureResult(const ServerFailure('Laporan tidak tersedia'));
    }
    return Success(data);
  }

  @override
  Future<Result<DashboardSummary>> getDashboard() async {
    final error = failure;
    if (error != null) return FailureResult(error);
    final data = dashboard;
    if (data == null) {
      return FailureResult(const ServerFailure('Dashboard tidak tersedia'));
    }
    return Success(data);
  }

  // ------------------------------------------------------ Impor/ekspor Excel
  ExportFile? exportFile;
  ImportSummary? importSummary;
  int importCalls = 0;
  String? lastImportFileName;
  Uint8List? lastImportBytes;
  String? lastExportRole;
  String? lastExportStatus;
  String? lastExportSearch;
  String? lastExportFormat;
  String? lastExportFrom;
  String? lastExportTo;

  ExportFile _exportFile(String fallbackName) =>
      exportFile ??
      ExportFile(
        name: fallbackName,
        bytes: Uint8List.fromList(const <int>[80, 75, 3, 4]),
        mimeType: PlatformFileGateway.xlsxMime,
      );

  @override
  Future<Result<ExportFile>> exportUsers({
    String? role,
    String? status,
    String? search,
  }) async {
    lastExportRole = role;
    lastExportStatus = status;
    lastExportSearch = search;
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(_exportFile('pengguna.xlsx'));
  }

  @override
  Future<Result<ExportFile>> downloadUserImportTemplate() async {
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(_exportFile('template-impor-pengguna.xlsx'));
  }

  @override
  Future<Result<ImportSummary>> importUsers({
    required Uint8List bytes,
    required String fileName,
  }) async {
    importCalls++;
    lastImportBytes = bytes;
    lastImportFileName = fileName;
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(
      importSummary ??
          const ImportSummary(
            total: 1,
            created: 1,
            updated: 0,
            failed: 0,
          ),
    );
  }

  @override
  Future<Result<ExportFile>> exportAttendanceReport({
    String? from,
    String? to,
    String? classId,
    String format = 'xlsx',
  }) async {
    lastExportFrom = from;
    lastExportTo = to;
    lastExportFormat = format;
    final error = failure;
    if (error != null) return FailureResult(error);
    return Success(_exportFile('laporan-absensi.$format'));
  }
}

/// Gerbang file palsu untuk menguji impor/ekspor tanpa plugin.
class FakeFileGateway implements FileGateway {
  FakeFileGateway({this.picked});

  /// File yang "dipilih" pengguna; `null` berarti dialog dibatalkan.
  PickedSpreadsheet? picked;

  /// Bila diisi, setiap pemanggilan melempar error ini.
  Object? error;

  /// Hasil lembar berbagi: `true` = pengguna memilih tujuan, `false` = ditutup.
  bool shareResult = true;

  final List<({String name, Uint8List bytes, String? mimeType})> shared =
      <({String name, Uint8List bytes, String? mimeType})>[];
  int pickCalls = 0;

  @override
  Future<PickedSpreadsheet?> pickSpreadsheet() async {
    pickCalls++;
    final failure = error;
    if (failure != null) throw failure;
    return picked;
  }

  @override
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String? mimeType,
  }) async {
    shared.add((name: name, bytes: bytes, mimeType: mimeType));
    final failure = error;
    if (failure != null) throw failure;
    return shareResult;
  }
}
