import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/glass_theme.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_dialog.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../admin/presentation/providers/admin_providers.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/utils/role_label.dart';

/// Tab profil: ringkasan akun + menu pengaturan, sesi, dan logout.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    final canOpenAdmin = ref.watch(canOpenAdminProvider);

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.profile, showBackButton: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          GlassCard(
            child: Row(
              children: [
                _Avatar(user: user),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall,
                      ),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (user != null) ...[
                            _Badge(
                              label: (user.requestedRole ?? user.role)
                                  .label(l10n),
                              color: AppColors.violet,
                            ),
                            _Badge(
                              label: user.status.label(l10n),
                              color: switch (user.status) {
                                AccountStatus.active => AppColors.mint,
                                AccountStatus.pending => AppColors.amber,
                                _ => AppColors.danger,
                              },
                            ),
                            if (user.className != null)
                              _Badge(
                                label: user.className!,
                                color: AppColors.blue,
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.account),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                GlassListTile(
                  icon: Icons.edit_outlined,
                  title: l10n.editProfile,
                  subtitle: l10n.editProfileDesc,
                  iconColor: AppColors.violet,
                  onTap: () => context.push('/profile/edit'),
                ),
                GlassListTile(
                  icon: Icons.lock_outline_rounded,
                  title: l10n.changePassword,
                  subtitle: l10n.changePasswordDesc,
                  iconColor: AppColors.pink,
                  onTap: () => context.push('/profile/password'),
                ),
                GlassListTile(
                  icon: Icons.settings_outlined,
                  title: l10n.settings,
                  onTap: () => context.push('/settings'),
                ),
                GlassListTile(
                  icon: Icons.devices_rounded,
                  title: l10n.sessions,
                  subtitle: l10n.sessionsDesc,
                  iconColor: AppColors.blue,
                  onTap: () => context.push('/sessions'),
                ),
                GlassListTile(
                  icon: Icons.logout_rounded,
                  title: l10n.logout,
                  iconColor: AppColors.danger,
                  onTap: () => _confirmLogout(context, ref),
                ),
              ],
            ),
          ),
          if (canOpenAdmin) ...[
            const SizedBox(height: 24),
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: GlassListTile(
                icon: Icons.admin_panel_settings_outlined,
                title: l10n.adminPanel,
                subtitle: l10n.adminPanelDesc,
                iconColor: AppColors.mint,
                onTap: () => context.push('/admin'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassDialog<bool>(
      context: context,
      child: Builder(
        builder: (dialogContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.logoutConfirmTitle, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              l10n.logoutConfirmDesc,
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

    if (confirmed ?? false) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.of(context);
    final avatarUrl = user?.avatarUrl;

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: glass.accentGradient,
        border: Border.all(color: glass.inkColor, width: 2.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl != null && avatarUrl.isNotEmpty
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _initials(context),
            )
          : _initials(context),
    );
  }

  Widget _initials(BuildContext context) {
    return Center(
      child: Text(
        user?.initials ?? '?',
        style: const TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 30,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
