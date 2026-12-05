import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/lock/presentation/providers/app_lock_controller.dart';
import 'features/settings/presentation/providers/settings_providers.dart';

/// Root aplikasi SmartAbsen.
class SmartAbsenApp extends ConsumerStatefulWidget {
  const SmartAbsenApp({super.key});

  @override
  ConsumerState<SmartAbsenApp> createState() => _SmartAbsenAppState();
}

class _SmartAbsenAppState extends ConsumerState<SmartAbsenApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Inisialisasi setelah frame pertama supaya context aman.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initialize());
    });
  }

  Future<void> _initialize() async {
    // Kunci aplikasi dimuat lebih dulu supaya guard router tidak "bocor"
    // menampilkan halaman login sebelum layar kunci muncul.
    await ref.read(appLockControllerProvider.notifier).initialize();
    await ref.read(authControllerProvider.notifier).bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kunci aplikasi saat masuk background.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(appLockControllerProvider.notifier).lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'SmartAbsen',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
