import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_absen/core/storage/local_storage.dart';
import 'package:smart_absen/features/lock/presentation/providers/app_lock_controller.dart';
import 'package:smart_absen/features/settings/presentation/pages/settings_page.dart';
import 'package:smart_absen/features/settings/presentation/providers/settings_providers.dart';

import '../../../helpers/test_harness.dart';

void main() {
  testWidgets('mengubah tema dan bahasa dari Pengaturan', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      buildSettingsTestApp(
        overrides: [
          localStorageProvider.overrideWithValue(LocalStorage(prefs)),
          appLockControllerProvider.overrideWith(
            (ref) => AppLockController(
              storage: const FlutterSecureStorage(),
              localAuth: LocalAuthentication(),
              onChanged: () {},
            ),
          ),
        ],
        child: const SettingsPage(),
      ),
    );

    // Riverpod 2.x: ambil container dari ProviderScope (bukan tester.container()).
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );

    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(container.read(localeProvider).languageCode, 'id');

    await tester.tap(find.text('Gelap'));
    await tester.pump();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(prefs.getString('theme_mode'), 'dark');

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(container.read(localeProvider).languageCode, 'en');
    expect(prefs.getString('locale'), 'en');

    // Label berubah mengikuti bahasa baru.
    expect(find.text('Appearance'), findsOneWidget);

    await finishTestApp(tester);
  });
}
