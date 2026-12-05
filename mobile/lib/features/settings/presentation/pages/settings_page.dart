import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../lock/presentation/providers/app_lock_controller.dart';
import '../providers/settings_providers.dart';
import '../widgets/pin_dialogs.dart';

/// Pengaturan: tema, bahasa, kunci aplikasi, sesi login, tentang.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final lock = ref.watch(appLockControllerProvider);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.settings),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          SectionHeader(title: l10n.appearance),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.theme, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l10n.themeSystem),
                      icon: const Icon(Icons.brightness_auto_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l10n.themeLight),
                      icon: const Icon(Icons.light_mode_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l10n.themeDark),
                      icon: const Icon(Icons.dark_mode_rounded),
                    ),
                  ],
                  selected: {themeMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(selection.first),
                ),
                const SizedBox(height: 20),
                Text(l10n.language, style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'id', label: Text(l10n.languageId)),
                    ButtonSegment(value: 'en', label: Text(l10n.languageEn)),
                  ],
                  selected: {locale.languageCode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => ref
                      .read(localeProvider.notifier)
                      .setLocale(Locale(selection.first)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.security),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: GlassListTile(
              icon: Icons.lock_outline_rounded,
              title: l10n.appLock,
              subtitle: lock.enabled
                  ? '${l10n.appLockOn} • ${l10n.appLockDesc}'
                  : l10n.appLockOff,
              iconColor: AppColors.mint,
              trailing: Switch(
                value: lock.enabled,
                onChanged: (value) => value
                    ? _enableLock(context, ref)
                    : _disableLock(context, ref),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.account),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: GlassListTile(
              icon: Icons.devices_rounded,
              title: l10n.sessions,
              subtitle: l10n.sessionsDesc,
              iconColor: AppColors.blue,
              onTap: () => context.push('/sessions'),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.about),
          GlassCard(
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l10n.aboutDesc, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _enableLock(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await showGlassDialog<bool>(
      context: context,
      child: const PinSetupDialog(),
    );
    if (result ?? false) {
      showSuccessToast(rootOverlayContext, l10n.lockEnabled);
    }
  }

  Future<void> _disableLock(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await showGlassDialog<bool>(
      context: context,
      child: const DisableLockDialog(),
    );
    if (result ?? false) {
      showSuccessToast(rootOverlayContext, l10n.lockDisabled);
    }
  }
}
