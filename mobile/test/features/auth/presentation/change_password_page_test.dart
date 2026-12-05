import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/features/auth/presentation/pages/change_password_page.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../../helpers/test_harness.dart';

void main() {
  Future<FakeAuthRepository> pumpPage(
    WidgetTester tester, {
    Failure? profileFailure,
    int revokedSessions = 0,
  }) async {
    final repository = FakeAuthRepository()
      ..profileFailure = profileFailure
      ..revokedSessions = revokedSessions;
    final controller =
        await buildLoggedInController(repository, buildUser());

    await tester.pumpWidget(
      buildTestApp(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const ChangePasswordPage(),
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

  testWidgets('menolak kata sandi lemah dan konfirmasi yang tidak sama',
      (tester) async {
    usePhoneViewport(tester);
    final repository = await pumpPage(tester);

    await tester.enterText(find.byType(GlassTextField).at(0), 'lama12345');
    await tester.enterText(find.byType(GlassTextField).at(1), 'pendek');
    await tester.enterText(find.byType(GlassTextField).at(2), 'lain');
    await tapSave(tester);

    // "Minimal 8 karakter" juga dipakai sebagai hint field kata sandi baru,
    // jadi error diperiksa lewat state FormField (bukan find.text).
    final newPassword = tester.state<FormFieldState<String>>(
      find.byType(TextFormField).at(1),
    );
    final confirmPassword = tester.state<FormFieldState<String>>(
      find.byType(TextFormField).at(2),
    );
    expect(newPassword.hasError, isTrue);
    expect(newPassword.errorText, 'Minimal 8 karakter');
    expect(confirmPassword.hasError, isTrue);
    expect(confirmPassword.errorText, 'Konfirmasi kata sandi tidak sama');
    expect(repository.changePasswordCalls, 0);

    await finishTestApp(tester);
  });

  testWidgets('berhasil mengganti kata sandi', (tester) async {
    usePhoneViewport(tester);
    final repository = await pumpPage(tester, revokedSessions: 2);

    await tester.enterText(find.byType(GlassTextField).at(0), 'lama12345');
    await tester.enterText(find.byType(GlassTextField).at(1), 'baru12345');
    await tester.enterText(find.byType(GlassTextField).at(2), 'baru12345');
    await tapSave(tester);

    expect(repository.changePasswordCalls, 1);
    expect(
      find.text('Kata sandi berhasil diubah. 2 sesi lain dihentikan'),
      findsOneWidget,
    );

    await finishTestApp(tester);
  });

  testWidgets('menampilkan error saat kata sandi saat ini salah',
      (tester) async {
    usePhoneViewport(tester);
    await pumpPage(
      tester,
      profileFailure: const ValidationFailure('Kata sandi saat ini salah'),
    );

    await tester.enterText(find.byType(GlassTextField).at(0), 'salah');
    await tester.enterText(find.byType(GlassTextField).at(1), 'baru12345');
    await tester.enterText(find.byType(GlassTextField).at(2), 'baru12345');
    await tapSave(tester);

    expect(find.text('Kata sandi saat ini salah'), findsOneWidget);

    await finishTestApp(tester);
  });
}
