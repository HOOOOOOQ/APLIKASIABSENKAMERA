import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/admin/domain/entities/attendance_report.dart';
import 'package:smart_absen/features/admin/presentation/pages/report_page.dart';
import 'package:smart_absen/features/admin/presentation/providers/admin_providers.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../helpers/test_harness.dart';

void main() {
  Future<void> pumpReport(
    WidgetTester tester, {
    required AttendanceReport report,
  }) async {
    final admin = FakeAdminRepository(report: report);
    final controller = await buildLoggedInController(
      FakeAuthRepository(),
      buildUser(role: UserRole.superAdmin),
    );

    await tester.pumpWidget(
      buildTestApp(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          adminRepositoryProvider.overrideWithValue(admin),
        ],
        child: const ReportPage(),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('menampilkan ringkasan, rekap harian, dan rekap siswa',
      (tester) async {
    usePhoneViewport(tester);
    await pumpReport(
      tester,
      report: const AttendanceReport(
        from: '2026-11-29',
        to: '2026-12-05',
        studentCount: 2,
        summary: AttendanceCounts(hadir: 8, terlambat: 1, izin: 1),
        summaryTotal: 10,
        summaryPersenHadir: 90,
        students: <StudentAttendanceRow>[
          StudentAttendanceRow(
            userId: 'u1',
            name: 'Budi Santoso',
            nis: '2201001',
            className: 'X IPA 1',
            accountStatus: 'active',
            counts: AttendanceCounts(hadir: 5),
            total: 5,
            persenHadir: 100,
          ),
          StudentAttendanceRow(
            userId: 'u2',
            name: 'Siti Aminah',
            nis: '2201002',
            className: 'X IPA 1',
            accountStatus: 'active',
            counts: AttendanceCounts(hadir: 3, terlambat: 1, izin: 1),
            total: 5,
            persenHadir: 80,
          ),
        ],
        daily: <DailyAttendance>[
          DailyAttendance(
            date: '2026-12-04',
            counts: AttendanceCounts(hadir: 2),
            total: 2,
          ),
          DailyAttendance(
            date: '2026-12-05',
            counts: AttendanceCounts(hadir: 6, terlambat: 1, izin: 1),
            total: 8,
          ),
        ],
      ),
    );

    expect(find.text('Tingkat kehadiran'), findsOneWidget);
    expect(find.text('90.0%'), findsOneWidget);
    expect(find.text('Rekap harian'), findsOneWidget);
    expect(find.text('Rekap per siswa'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('100.0%'), findsOneWidget);
    expect(find.text('80.0%'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan empty state saat tidak ada siswa', (tester) async {
    usePhoneViewport(tester);
    await pumpReport(
      tester,
      report: const AttendanceReport(
        from: '2026-11-29',
        to: '2026-12-05',
        studentCount: 0,
        summary: AttendanceCounts(),
        summaryTotal: 0,
        summaryPersenHadir: 0,
        students: <StudentAttendanceRow>[],
        daily: <DailyAttendance>[],
      ),
    );

    expect(find.text('Belum ada data'), findsOneWidget);

    await finishTestApp(tester);
  });
}
