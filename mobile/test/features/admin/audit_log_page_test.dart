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

  /// Menggulir chip filter sampai [action] terlihat, lalu mengetuknya.
  ///
  /// Chip filter berada di ListView horizontal: pada layar uji, font uji
  /// membuat chip jauh lebih lebar sehingga sebagian bisa berada di luar
  /// area terlihat. Finder bawaan hanya mencari widget yang terlihat, jadi
  /// pencarian awal memakai `skipOffstage: false`.
  Future<void> tapActionChip(WidgetTester tester, String action) async {
    await tester.ensureVisible(find.text(action, skipOffstage: false).first);
    await tester.pump();
    await tester.tap(find.text(action).first);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('menampilkan audit log beserta filter action', (tester) async {
    usePhoneViewport(tester);
    await pumpLogs(tester);

    // Action muncul di chip filter dan di judul entri.
    expect(find.text('user.approve', skipOffstage: false), findsNWidgets(2));
    expect(find.text('schedule.create', skipOffstage: false), findsNWidgets(2));
    expect(find.text('siti@sekolah.sch.id'), findsOneWidget);
    expect(find.textContaining('Staf TU'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('memfilter daftar berdasarkan action', (tester) async {
    usePhoneViewport(tester);
    await pumpLogs(tester);

    await tapActionChip(tester, 'user.approve');

    // Hanya chip filter yang tersisa untuk action lain.
    expect(find.text('user.approve', skipOffstage: false), findsNWidgets(2));
    expect(find.text('schedule.create', skipOffstage: false), findsOneWidget);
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
