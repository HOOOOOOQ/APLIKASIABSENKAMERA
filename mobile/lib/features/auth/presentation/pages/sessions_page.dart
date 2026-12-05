import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_empty_state.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../domain/entities/auth_session.dart';
import '../providers/auth_providers.dart';

/// Daftar sesi login aktif + cabut sesi / logout semua perangkat.
class SessionsPage extends ConsumerWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sessionsAsync = ref.watch(sessionsProvider);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.sessions),
      body: sessionsAsync.when(
        data: (sessions) {
          if (sessions.isEmpty) {
            return MangaEmptyState(
              title: l10n.noSessions,
              message: l10n.sessionsDesc,
              mood: MascotMood.surprised,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              for (final session in sessions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SessionTile(
                    session: session,
                    onRevoke: session.isCurrent
                        ? null
                        : () => _revoke(context, ref, session),
                  ),
                ),
              const SizedBox(height: 12),
              GlassButton(
                label: l10n.logoutAll,
                icon: Icons.power_settings_new_rounded,
                variant: GlassButtonVariant.danger,
                onPressed: () => _logoutAll(context, ref),
              ),
            ],
          );
        },
        loading: () => const ShimmerListPlaceholder(),
        error: (error, _) => MangaEmptyState(
          title: l10n.sessions,
          message: error is Failure ? error.message : error.toString(),
          mood: MascotMood.sad,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(sessionsProvider),
        ),
      ),
    );
  }

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    DeviceSession session,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassDialog<bool>(
      context: context,
      child: Builder(
        builder: (dialogContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.revokeSessionTitle,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.revokeSessionDesc,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: GlassButton(
                    label: l10n.cancel,
                    variant: GlassButtonVariant.secondary,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton(
                    label: l10n.revoke,
                    variant: GlassButtonVariant.danger,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!(confirmed ?? false)) return;

    final result = await ref.read(revokeSessionProvider)(session.id);
    switch (result) {
      case Success():
        ref.invalidate(sessionsProvider);
        showSuccessToast(rootOverlayContext, l10n.sessionRevoked);
      case FailureResult(:final failure):
        showErrorToast(rootOverlayContext, failure.message);
    }
  }

  Future<void> _logoutAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassDialog<bool>(
      context: context,
      child: Builder(
        builder: (dialogContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.logoutAll,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.logoutAllConfirm,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: GlassButton(
                    label: l10n.cancel,
                    variant: GlassButtonVariant.secondary,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton(
                    label: l10n.logout,
                    variant: GlassButtonVariant.danger,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!(confirmed ?? false)) return;

    await ref.read(authControllerProvider.notifier).logout(allDevices: true);
    showSuccessToast(rootOverlayContext, l10n.loggedOutAll);
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, this.onRevoke});

  final DeviceSession session;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    final icon = switch (session.platform) {
      'android' => Icons.android_rounded,
      'ios' => Icons.phone_iphone_rounded,
      'web' => Icons.language_rounded,
      _ => Icons.devices_other_rounded,
    };

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: glass.accentGradient,
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        session.deviceName.isEmpty
                            ? l10n.unknownDevice
                            : session.deviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (session.isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.mint.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          l10n.thisDevice,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.lastActive}: '
                  '${Formatters.relative(session.lastActiveAt, locale: locale, justNow: l10n.justNow)}',
                  style: theme.textTheme.bodySmall,
                ),
                if (session.ipAddress != null)
                  Text(session.ipAddress!, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onRevoke != null)
            IconButton(
              onPressed: onRevoke,
              icon: const Icon(Icons.logout_rounded),
              color: AppColors.danger,
              tooltip: l10n.revoke,
            ),
        ],
      ),
    );
  }
}
