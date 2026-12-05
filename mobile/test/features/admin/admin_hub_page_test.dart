import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/admin/domain/entities/attendance_report.dart';
import 'package:smart_absen/features/admin/domain/entities/dashboard_summary.dart';
import 'package:smart_absen/features/admin/presentation/pages/admin_hub_page.dart';
import 'package:smart_absen/features/admin/presentation/providers/admin_providers.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../helpers/test_harness.dart';

void main() {
  Future<void> pumpHub(WidgetTester tester, {required User actor}) async {
    final admin = FakeAdminRepository(
      dashboard: const DashboardSummary(
        today: '2026-12-05',
        users: UserStats(total: 42, byStatus: <String, int>{'pending': 3}),
        classes: 7,
        subjects: 10,
        attendanceToday: AttendanceCounts(hadir: 20),
        recentAudit: <Never>[],
      ),
    );
    final controller =
        await buildLoggedInController(FakeAuthRepository(), actor);

    await tester.pumpWidget(
      buildTestApp(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          adminRepositoryProvider.overrideWithValue(admin),
        ],
        child: const AdminHubPage(),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('super admin melihat semua menu dan ringkasan sekolah',
      (tester) async {
    usePhoneViewport(tester);
    await pumpHub(tester, actor: buildUser(role: UserRole.superAdmin));

    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.text('Laporan absensi'), findsOneWidget);
    expect(find.text('Audit log'), findsOneWidget);
    expect(find.text('Ringkasan sekolah'), findsOneWidget);
    expect(find.text('Total akun'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('guru mapel hanya melihat menu laporan', (tester) async {
    usePhoneViewport(tester);
    await pumpHub(tester, actor: buildUser(role: UserRole.guruMapel));

    expect(find.text('Laporan absensi'), findsOneWidget);
    expect(find.text('Pengguna'), findsNothing);
    expect(find.text('Audit log'), findsNothing);
    expect(find.text('Ringkasan sekolah'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('staf TU melihat pengguna dan laporan, tanpa audit log',
      (tester) async {
    usePhoneViewport(tester);
    await pumpHub(tester, actor: buildUser(role: UserRole.stafTu));

    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.text('Laporan absensi'), findsOneWidget);
    expect(find.text('Audit log'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('siswa melihat pesan tanpa akses admin', (tester) async {
    usePhoneViewport(tester);
    await pumpHub(tester, actor: buildUser());

    expect(find.text('Akses admin tidak tersedia'), findsOneWidget);
    expect(find.text('Pengguna'), findsNothing);

    await finishTestApp(tester);
  });
}
