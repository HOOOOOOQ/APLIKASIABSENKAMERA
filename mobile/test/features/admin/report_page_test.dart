import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/platform/file_gateway.dart';
import 'package:smart_absen/features/admin/domain/entities/attendance_report.dart';
import 'package:smart_absen/features/admin/presentation/pages/report_page.dart';
import 'package:smart_absen/features/admin/presentation/providers/admin_providers.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../helpers/test_harness.dart';

const _report = AttendanceReport(
  from: '2026-11-29',
  to: '2026-12-05',
  studentCount: 1,
  summary: AttendanceCounts(hadir: 5),
  summaryTotal: 5,
  summaryPersenHadir: 100,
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
  ],
  daily: <DailyAttendance>[
    DailyAttendance(
      date: '2026-12-05',
      counts: AttendanceCounts(hadir: 5),
      total: 5,
    ),
  ],
);

void main() {
  Future<({FakeAdminRepository admin, FakeFileGateway gateway})> pumpReport(
    WidgetTester tester, {
    required AttendanceReport report,
    User? actor,
  }) async {
    final admin = FakeAdminRepository(report: report);
    final gateway = FakeFileGateway();
    final controller = await buildLoggedInController(
      FakeAuthRepository(),
      actor ?? buildUser(role: UserRole.superAdmin),
    );

    await tester.pumpWidget(
      buildTestApp(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          adminRepositoryProvider.overrideWithValue(admin),
          fileGatewayProvider.overrideWithValue(gateway),
        ],
        child: const ReportPage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    return (admin: admin, gateway: gateway);
  }

  /// Membuka menu ekspor lalu mengetuk salah satu butirnya.
  Future<void> openExportMenu(WidgetTester tester, String item) async {
    // Toast sukses unduhan sebelumnya menutupi app bar; tunggu sampai hilang.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    await tester.tap(find.byTooltip('Ekspor laporan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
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

  testWidgets('mengekspor laporan ke Excel dan PDF', (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpReport(tester, report: _report);

    await openExportMenu(tester, 'Ekspor Excel');

    expect(admin.lastExportFormat, 'xlsx');
    expect(admin.lastExportFrom, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(admin.lastExportTo, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(gateway.shared.single.name, 'laporan-absensi.xlsx');
    expect(find.text('File siap disimpan'), findsOneWidget);

    await openExportMenu(tester, 'Ekspor PDF');

    expect(admin.lastExportFormat, 'pdf');
    expect(gateway.shared.length, 2);
    expect(gateway.shared.last.name, 'laporan-absensi.pdf');

    await finishTestApp(tester);
  });

  testWidgets('tanpa permission reports.export tidak ada menu ekspor',
      (tester) async {
    usePhoneViewport(tester);
    await pumpReport(
      tester,
      report: _report,
      actor: buildUser(role: UserRole.guruMapel),
    );

    expect(find.byTooltip('Ekspor laporan'), findsNothing);

    await finishTestApp(tester);
  });
}
