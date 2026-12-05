import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/manga_panel.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/speech_bubble.dart';
import '../providers/auth_providers.dart';
import '../providers/auth_state.dart';

/// Halaman tunggu verifikasi admin (status pending) atau akun ditolak.
class PendingVerificationPage extends ConsumerStatefulWidget {
  const PendingVerificationPage({super.key});

  @override
  ConsumerState<PendingVerificationPage> createState() =>
      _PendingVerificationPageState();
}

class _PendingVerificationPageState
    extends ConsumerState<PendingVerificationPage> {
  bool _isChecking = false;

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);
    final failure =
        await ref.read(authControllerProvider.notifier).refreshProfile();
    if (!mounted) return;
    setState(() => _isChecking = false);
    if (failure != null) showErrorToast(context, failure.message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final isRejected = auth.status == AuthStatus.rejected;
    final reason = auth.user?.rejectionReason;

    return GlassScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                MangaPanel(
                  caption: isRejected ? 'X' : '...',
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 26,
                  ),
                  child: Column(
                    children: [
                      MascotWidget(
                        mood: isRejected
                            ? MascotMood.sad
                            : MascotMood.surprised,
                        size: 170,
                      ),
                      const SizedBox(height: 12),
                      SpeechBubble(
                        child: Text(
                          isRejected ? l10n.rejectedDesc : l10n.mascotPending,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  isRejected ? l10n.rejectedTitle : l10n.pendingTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  isRejected ? l10n.rejectedDesc : l10n.pendingDesc,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                if (isRejected && reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.rejectionReason,
                          style: theme.textTheme.labelMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(reason, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 26),
                GlassButton(
                  label: l10n.checkStatus,
                  icon: Icons.refresh_rounded,
                  isLoading: _isChecking,
                  onPressed: _isChecking ? null : _checkStatus,
                ),
                const SizedBox(height: 12),
                GlassButton(
                  label: l10n.logout,
                  icon: Icons.logout_rounded,
                  variant: GlassButtonVariant.secondary,
                  onPressed: _isChecking
                      ? null
                      : () => ref.read(authControllerProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
