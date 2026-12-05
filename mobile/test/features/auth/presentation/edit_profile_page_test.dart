import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/pages/edit_profile_page.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../../helpers/test_harness.dart';

void main() {
  Future<FakeAuthRepository> pumpEdit(
    WidgetTester tester, {
    required User user,
    Failure? profileFailure,
  }) async {
    final repository = FakeAuthRepository()..profileFailure = profileFailure;
    final controller = await buildLoggedInController(repository, user);

    await tester.pumpWidget(
      buildTestApp(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const EditProfilePage(),
      ),
    );
    await tester.pump();
    return repository;
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('mengisi form dari data profil pengguna', (tester) async {
    usePhoneViewport(tester);
    await pumpEdit(
      tester,
      user: buildUser(name: 'Budi Santoso', phone: '081234567890'),
    );

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('menolak nama kosong, nomor HP salah, dan URL tidak valid',
      (tester) async {
    usePhoneViewport(tester);
    final repository = await pumpEdit(tester, user: buildUser());

    await tester.enterText(find.byType(GlassTextField).at(0), '');
    await tester.enterText(find.byType(GlassTextField).at(1), '123');
    await tester.enterText(find.byType(GlassTextField).at(4), 'bukan-url');
    await tapSave(tester);

    expect(find.text('Wajib diisi'), findsOneWidget);
    expect(find.text('Nomor HP tidak valid'), findsOneWidget);
    expect(find.text('URL tidak valid'), findsOneWidget);
    expect(repository.lastProfileInput, isNull);

    await finishTestApp(tester);
  });

  testWidgets('menyimpan profil dengan nomor HP yang dinormalkan',
      (tester) async {
    usePhoneViewport(tester);
    final repository = await pumpEdit(tester, user: buildUser());

    await tester.enterText(find.byType(GlassTextField).at(0), 'Budi S.');
    await tester.enterText(find.byType(GlassTextField).at(1), '0812-3456 7890');
    await tapSave(tester);

    expect(repository.lastProfileInput?.name, 'Budi S.');
    expect(repository.lastProfileInput?.phone, '081234567890');
    expect(repository.lastProfileInput?.bio, isNull);
    expect(repository.lastProfileInput?.birthDate, isNull);
    expect(find.text('Profil berhasil disimpan'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan toast error saat server menolak', (tester) async {
    usePhoneViewport(tester);
    await pumpEdit(
      tester,
      user: buildUser(),
      profileFailure: const ValidationFailure('Nomor sudah dipakai'),
    );

    await tapSave(tester);

    expect(find.text('Nomor sudah dipakai'), findsOneWidget);
    expect(find.text('Profil berhasil disimpan'), findsNothing);

    await finishTestApp(tester);
  });
}
