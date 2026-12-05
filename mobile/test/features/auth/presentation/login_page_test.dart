import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/widgets/glass_text_field.dart';
import 'package:smart_absen/features/auth/presentation/pages/login_page.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';

import '../../../helpers/test_harness.dart';

void main() {
  Widget appWith(FakeAuthRepository repository) => buildTestApp(
        overrides: [
          authControllerProvider
              .overrideWith((ref) => buildTestController(repository)),
        ],
        child: const LoginPage(),
      );

  testWidgets('menampilkan form login dan menolak input kosong',
      (tester) async {
    final repository = FakeAuthRepository();
    usePhoneViewport(tester);

    await tester.pumpWidget(appWith(repository));

    expect(find.text('Selamat datang kembali!'), findsOneWidget);
    expect(find.byType(GlassTextField), findsNWidgets(2));

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Wajib diisi'), findsNWidgets(2));
    expect(repository.loginCalls, 0);

    await finishTestApp(tester);
  });

  testWidgets('menolak format email yang salah', (tester) async {
    final repository = FakeAuthRepository();
    usePhoneViewport(tester);

    await tester.pumpWidget(appWith(repository));

    await tester.enterText(find.byType(GlassTextField).first, 'budi');
    await tester.enterText(find.byType(GlassTextField).last, 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(repository.loginCalls, 0);

    await finishTestApp(tester);
  });

  testWidgets('menampilkan toast error saat login gagal', (tester) async {
    final repository = FakeAuthRepository(
      failure: const AuthFailure('Email atau password salah'),
    );
    usePhoneViewport(tester);

    await tester.pumpWidget(appWith(repository));

    await tester.enterText(
      find.byType(GlassTextField).first,
      'budi@sekolah.sch.id',
    );
    await tester.enterText(find.byType(GlassTextField).last, 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.loginCalls, 1);
    expect(find.text('Email atau password salah'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('tidak menampilkan error saat login berhasil', (tester) async {
    final repository = FakeAuthRepository();
    usePhoneViewport(tester);

    await tester.pumpWidget(appWith(repository));

    await tester.enterText(
      find.byType(GlassTextField).first,
      'budi@sekolah.sch.id',
    );
    await tester.enterText(find.byType(GlassTextField).last, 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.loginCalls, 1);
    expect(find.byType(SnackBar), findsNothing);

    await finishTestApp(tester);
  });
}
