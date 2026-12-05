import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';
import 'package:smart_absen/features/auth/presentation/providers/auth_providers.dart';
import 'package:smart_absen/features/home/presentation/pages/profile_page.dart';

import '../../../helpers/test_harness.dart';

void main() {
  Future<void> pumpProfile(WidgetTester tester, {required User actor}) async {
    final controller =
        await buildLoggedInController(FakeAuthRepository(), actor);

    await tester.pumpWidget(
      buildTestApp(
        overrides: [authControllerProvider.overrideWith((ref) => controller)],
        child: const ProfilePage(),
      ),
    );
    await tester.pump();
  }

  testWidgets('menampilkan menu edit profil dan ganti kata sandi',
      (tester) async {
    usePhoneViewport(tester);
    await pumpProfile(tester, actor: buildUser());

    expect(find.text('Edit profil'), findsOneWidget);
    expect(find.text('Ganti kata sandi'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Sesi login'), findsOneWidget);

    await finishTestApp(tester);
  });

  testWidgets('siswa tidak melihat menu panel admin', (tester) async {
    usePhoneViewport(tester);
    await pumpProfile(tester, actor: buildUser());

    expect(find.text('Panel Admin'), findsNothing);

    await finishTestApp(tester);
  });

  testWidgets('super admin melihat menu panel admin', (tester) async {
    usePhoneViewport(tester);
    await pumpProfile(tester, actor: buildUser(role: UserRole.superAdmin));

    expect(find.text('Panel Admin'), findsOneWidget);

    await finishTestApp(tester);
  });
}
