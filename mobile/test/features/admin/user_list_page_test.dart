import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/features/admin/domain/entities/user_status_action.dart';
import 'package:smart_absen/features/admin/presentation/pages/user_list_page.dart';
import 'package:smart_absen/features/admin/presentation/providers/admin_providers.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_absen/features/classes/domain/entities/school_class.dart';
import 'package:smart_absen/features/classes/presentation/providers/class_providers.dart';

import '../../helpers/test_harness.dart';

void main() {
  final pendingUser = buildUser(
    id: 'u2',
    name: 'Siti Aminah',
    email: 'siti@sekolah.sch.id',
    status: AccountStatus.pending,
    requestedRole: UserRole.siswa,
    nis: '2201001',
    classId: 'c1',
    className: 'X IPA 1',
    createdAt: DateTime(2026, 12, 1),
  );
  final activeUser = buildUser(
    id: 'u3',
    name: 'Andi Pratama',
    email: 'andi@sekolah.sch.id',
    role: UserRole.guruMapel,
  );

  Future<FakeAdminRepository> pumpList(
    WidgetTester tester, {
    required User actor,
    List<User>? users,
    Failure? failure,
  }) async {
    final admin = FakeAdminRepository(
      users: users ?? <User>[pendingUser, activeUser],
      failure: failure,
    );
    final controller =
        await buildLoggedInController(FakeAuthRepository(), actor);

    await tester.pumpWidget(
      buildTestApp(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          adminRepositoryProvider.overrideWithValue(admin),
          schoolClassesProvider.overrideWith(
            (ref) async => const <SchoolClass>[
              SchoolClass(id: 'c1', name: 'X IPA 1'),
              SchoolClass(id: 'c2', name: 'X IPS 1'),
            ],
          ),
        ],
        child: const UserListPage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    return admin;
  }

  Future<void> openSheet(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('menampilkan daftar akun dan memfilter berdasarkan status',
      (tester) async {
    usePhoneViewport(tester);
    final admin =
        await pumpList(tester, actor: buildUser(role: UserRole.superAdmin));

    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(admin.lastStatus, isNull);

    await tester.tap(find.text('Menunggu').first);
    await tester.pump();
    await tester.pump();

    expect(admin.lastStatus, 'pending');
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('menyetujui akun yang menunggu verifikasi', (tester) async {
    usePhoneViewport(tester);
    final admin =
        await pumpList(tester, actor: buildUser(role: UserRole.superAdmin));

    await openSheet(tester, 'Siti Aminah');
    expect(find.text('Detail akun'), findsOneWidget);

    await tester.ensureVisible(find.text('Setujui'));
    await tester.pump();
    await tester.tap(find.text('Setujui'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(admin.statusChanges.length, 1);
    expect(admin.statusChanges.single.id, 'u2');
    expect(admin.statusChanges.single.action, UserStatusAction.approve);
    expect(admin.statusChanges.single.role, UserRole.siswa);
    expect(admin.statusChanges.single.classId, 'c1');
    expect(find.text('Status akun diperbarui'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('menolak akun wajib mengisi alasan', (tester) async {
    usePhoneViewport(tester);
    final admin =
        await pumpList(tester, actor: buildUser(role: UserRole.superAdmin));

    await openSheet(tester, 'Siti Aminah');

    await tester.ensureVisible(find.text('Tolak'));
    await tester.pump();
    await tester.tap(find.text('Tolak'));
    await tester.pump();

    expect(find.text('Alasan wajib diisi'), findsOneWidget);
    expect(admin.statusChanges, isEmpty);

    await tester.enterText(
      find.widgetWithText(GlassTextField, 'Alasan'),
      'Data NIS tidak valid',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Tolak'));
    await tester.pump();
    await tester.tap(find.text('Tolak'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(admin.statusChanges.length, 1);
    expect(admin.statusChanges.single.action, UserStatusAction.reject);
    expect(admin.statusChanges.single.reason, 'Data NIS tidak valid');

    await finishTestApp(tester);
  });

  testWidgets('menangguhkan akun aktif', (tester) async {
    usePhoneViewport(tester);
    final admin =
        await pumpList(tester, actor: buildUser(role: UserRole.superAdmin));

    await openSheet(tester, 'Andi Pratama');

    await tester.enterText(
      find.widgetWithText(GlassTextField, 'Alasan'),
      'Pelanggaran aturan sekolah',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Tangguhkan'));
    await tester.pump();
    await tester.tap(find.text('Tangguhkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(admin.statusChanges.single.action, UserStatusAction.suspend);
    expect(admin.statusChanges.single.reason, 'Pelanggaran aturan sekolah');

    await finishTestApp(tester);
  });

  testWidgets('tanpa permission users.approve tidak ada tombol aksi',
      (tester) async {
    usePhoneViewport(tester);
    final admin =
        await pumpList(tester, actor: buildUser(role: UserRole.waliKelas));

    await openSheet(tester, 'Siti Aminah');

    expect(find.text('Detail akun'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
    expect(admin.statusChanges, isEmpty);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan error dan tombol coba lagi', (tester) async {
    usePhoneViewport(tester);
    await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
      failure: const ServerFailure('Akses ditolak'),
    );

    expect(find.text('Akses ditolak'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await finishTestApp(tester);
  });
}
