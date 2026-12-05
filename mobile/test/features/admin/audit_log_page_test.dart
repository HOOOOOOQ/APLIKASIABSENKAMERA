import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/features/admin/domain/entities/audit_log.dart';
import 'package:smart_absen/features/admin/presentation/pages/audit_log_page.dart';
import 'package:smart_absen/features/admin/presentation/providers/admin_providers.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../helpers/test_harness.dart';

void main() {
  Future<FakeAdminRepository> pumpLogs(
    WidgetTester tester, {
    Failure? failure,
  }) async {
    final admin = FakeAdminRepository(
      auditLogs: <AuditLog>[
        AuditLog(
          id: 'l1',
          action: 'user.approve',
          createdAt: DateTime(2026, 12, 5, 8, 30),
          actorName: 'Staf TU',
          actorRole: 'staf_tu',
          targetLabel: 'siti@sekolah.sch.id',
          ipAddress: '10.0.0.5',
        ),
        AuditLog(
          id: 'l2',
          action: 'schedule.create',
          createdAt: DateTime(2026, 12, 4, 9),
          actorName: 'Wakasek',
          actorRole: 'wakasek_kurikulum',
        ),
      ],
      auditActions: <String>['user.approve', 'schedule.create'],
      failure: failure,
    );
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
        child: const AuditLogPage(),
      ),
    );
    await tester.pump();
    await tester.pump();
    return admin;
  }

  testWidgets('menampilkan audit log beserta filter action', (tester) async {
    usePhoneViewport(tester);
    await pumpLogs(tester);

    // Action muncul di chip filter dan di judul entri.
    expect(find.text('user.approve'), findsNWidgets(2));
    expect(find.text('schedule.create'), findsNWidgets(2));
    expect(find.text('siti@sekolah.sch.id'), findsOneWidget);
    expect(find.textContaining('Staf TU'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('memfilter daftar berdasarkan action', (tester) async {
    usePhoneViewport(tester);
    await pumpLogs(tester);

    await tester.tap(find.text('user.approve').first);
    await tester.pump();
    await tester.pump();

    // Hanya chip filter yang tersisa untuk action lain.
    expect(find.text('user.approve'), findsNWidgets(2));
    expect(find.text('schedule.create'), findsOneWidget);
    expect(find.text('siti@sekolah.sch.id'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan error dan tombol coba lagi', (tester) async {
    usePhoneViewport(tester);
    await pumpLogs(tester, failure: const ServerFailure('Akses ditolak'));

    expect(find.text('Akses ditolak'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await finishTestApp(tester);
  });
}
