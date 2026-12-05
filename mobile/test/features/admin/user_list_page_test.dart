import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/platform/file_gateway.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/features/admin/domain/entities/import_summary.dart';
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

  Future<({FakeAdminRepository admin, FakeFileGateway gateway})> pumpList(
    WidgetTester tester, {
    required User actor,
    List<User>? users,
    Failure? failure,
    FakeFileGateway? gateway,
  }) async {
    final admin = FakeAdminRepository(
      users: users ?? <User>[pendingUser, activeUser],
      failure: failure,
    );
    final files = gateway ?? FakeFileGateway();
    final controller =
        await buildLoggedInController(FakeAuthRepository(), actor);

    await tester.pumpWidget(
      buildTestApp(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          adminRepositoryProvider.overrideWithValue(admin),
          fileGatewayProvider.overrideWithValue(files),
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
    return (admin: admin, gateway: files);
  }

  /// Membuka menu Excel lalu mengetuk salah satu butirnya.
  Future<void> openSpreadsheetMenu(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Menu Excel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> openSheet(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Menggulir sheet sampai [label] masuk area terlihat.
  ///
  /// Isi sheet berupa ListView yang bisa melebihi tinggi layar. Finder bawaan
  /// (`skipOffstage: true`) hanya mencari widget yang terlihat, dan item di
  /// luar cache ListView belum dibangun sama sekali. Karena itu pencarian
  /// memakai `skipOffstage: false`, dan ListView di dalam sheet digulir
  /// langsung lewat posisinya: gesture drag bisa tertahan oleh field teks.
  Future<void> scrollTo(WidgetTester tester, String label) async {
    final anywhere = find.text(label, skipOffstage: false);
    final sheetList = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(ListView),
        )
        .last;
    // Scrollable milik ListView (bukan milik field teks di dalamnya).
    final scrollable = find
        .descendant(of: sheetList, matching: find.byType(Scrollable))
        .first;

    for (var i = 0; i < 20 && anywhere.evaluate().isEmpty; i++) {
      final position = tester.state<ScrollableState>(scrollable).position;
      if (position.pixels >= position.maxScrollExtent) break;
      final target = position.pixels + position.viewportDimension;
      position.jumpTo(
        target > position.maxScrollExtent ? position.maxScrollExtent : target,
      );
      await tester.pump();
    }

    await tester.ensureVisible(anywhere);
    await tester.pump();
  }

  testWidgets('menampilkan daftar akun dan memfilter berdasarkan status',
      (tester) async {
    usePhoneViewport(tester);
    final admin =
        (await pumpList(tester, actor: buildUser(role: UserRole.superAdmin)))
            .admin;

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
        (await pumpList(tester, actor: buildUser(role: UserRole.superAdmin)))
            .admin;

    await openSheet(tester, 'Siti Aminah');
    expect(find.text('Detail akun'), findsOneWidget);

    await scrollTo(tester, 'Setujui');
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
        (await pumpList(tester, actor: buildUser(role: UserRole.superAdmin)))
            .admin;

    await openSheet(tester, 'Siti Aminah');

    await scrollTo(tester, 'Tolak');
    await tester.tap(find.text('Tolak'));
    await tester.pump();

    // Pesan error muncul di bawah field alasan, jadi di atas tombol yang
    // baru saja diketuk: gulir dulu supaya terlihat.
    await scrollTo(tester, 'Alasan wajib diisi');
    expect(find.text('Alasan wajib diisi'), findsOneWidget);
    expect(admin.statusChanges, isEmpty);

    await scrollTo(tester, 'Alasan');
    await tester.enterText(
      find.widgetWithText(GlassTextField, 'Alasan'),
      'Data NIS tidak valid',
    );
    await tester.pump();
    await scrollTo(tester, 'Tolak');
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
        (await pumpList(tester, actor: buildUser(role: UserRole.superAdmin)))
            .admin;

    await openSheet(tester, 'Andi Pratama');

    await scrollTo(tester, 'Alasan');
    await tester.enterText(
      find.widgetWithText(GlassTextField, 'Alasan'),
      'Pelanggaran aturan sekolah',
    );
    await tester.pump();
    await scrollTo(tester, 'Tangguhkan');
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
        (await pumpList(tester, actor: buildUser(role: UserRole.waliKelas)))
            .admin;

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

  testWidgets('mengekspor daftar akun sesuai filter ke Excel', (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
    );

    await tester.tap(find.text('Menunggu').first);
    await tester.pump();
    await tester.pump();

    await openSpreadsheetMenu(tester, 'Ekspor Excel');

    expect(admin.lastExportStatus, 'pending');
    expect(admin.lastExportRole, isNull);
    expect(gateway.shared.single.name, 'pengguna.xlsx');
    expect(find.text('File siap disimpan'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('mengunduh template impor', (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
    );

    await openSpreadsheetMenu(tester, 'Unduh template');

    expect(gateway.shared.single.name, 'template-impor-pengguna.xlsx');
    expect(admin.importCalls, 0);

    await finishTestApp(tester);
  });

  testWidgets('mengimpor akun dari Excel dan menampilkan ringkasan',
      (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
      gateway: FakeFileGateway(
        picked: PickedSpreadsheet(
          name: 'akun.xlsx',
          bytes: Uint8List.fromList(const <int>[1, 2, 3]),
        ),
      ),
    );
    admin.importSummary = const ImportSummary(
      total: 4,
      created: 2,
      updated: 1,
      failed: 1,
      errors: <ImportRowError>[
        ImportRowError(row: 5, message: 'Email sudah dipakai'),
      ],
    );

    await openSpreadsheetMenu(tester, 'Impor Excel');

    expect(gateway.pickCalls, 1);
    expect(admin.importCalls, 1);
    expect(admin.lastImportFileName, 'akun.xlsx');
    expect(admin.lastImportBytes, Uint8List.fromList(const <int>[1, 2, 3]));
    expect(find.text('Hasil impor'), findsOneWidget);
    expect(find.text('Total 4'), findsOneWidget);
    expect(find.text('Dibuat 2'), findsOneWidget);
    expect(find.text('Diperbarui 1'), findsOneWidget);
    expect(find.text('Gagal 1'), findsOneWidget);
    expect(find.text('Baris 5'), findsOneWidget);
    expect(find.text('Email sudah dipakai'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Hasil impor'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('tidak mengimpor saat dialog pilih file dibatalkan',
      (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
    );

    await openSpreadsheetMenu(tester, 'Impor Excel');

    expect(gateway.pickCalls, 1);
    expect(admin.importCalls, 0);
    expect(find.text('Hasil impor'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan error saat impor ditolak server', (tester) async {
    usePhoneViewport(tester);
    final (:admin, :gateway) = await pumpList(
      tester,
      actor: buildUser(role: UserRole.superAdmin),
      failure: const ServerFailure('Akses ditolak'),
      gateway: FakeFileGateway(
        picked: PickedSpreadsheet(
          name: 'akun.xlsx',
          bytes: Uint8List.fromList(const <int>[1]),
        ),
      ),
    );

    await openSpreadsheetMenu(tester, 'Impor Excel');

    expect(gateway.pickCalls, 1);
    expect(admin.importCalls, 1);
    expect(find.text('Hasil impor'), findsNothing);
    // Pesan yang sama juga tampil di empty state daftar akun.
    expect(find.text('Akses ditolak'), findsWidgets);

    await finishTestApp(tester);
  });

  testWidgets('tanpa permission impor/ekspor tidak ada menu Excel',
      (tester) async {
    usePhoneViewport(tester);
    await pumpList(tester, actor: buildUser(role: UserRole.waliKelas));

    expect(find.byTooltip('Menu Excel'), findsNothing);

    await finishTestApp(tester);
  });
}
