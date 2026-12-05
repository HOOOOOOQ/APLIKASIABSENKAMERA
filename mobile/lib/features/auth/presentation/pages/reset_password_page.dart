import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../providers/auth_providers.dart';

/// Langkah 3 lupa password: simpan kata sandi baru.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key, required this.resetToken});

  final String resetToken;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context);

    final failure = await ref
        .read(authControllerProvider.notifier)
        .resetPassword(
          resetToken: widget.resetToken,
          newPassword: _passwordController.text,
        );

    if (failure != null) {
      showErrorToast(mounted ? context : null, failure.message);
      return;
    }

    showSuccessBurst('SUGOI!');
    showSuccessToast(mounted ? context : null, l10n.passwordResetSuccess);
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.resetTitle),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const MascotWidget(mood: MascotMood.happy, size: 100),
                const SizedBox(height: 16),
                GlassCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.resetSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 22),
                        GlassTextField(
                          label: l10n.newPassword,
                          controller: _passwordController,
                          hintText: l10n.passwordHint,
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: (value) => Validators.password(
                            value,
                            emptyMessage: l10n.fieldRequired,
                            tooShortMessage: l10n.passwordTooShort,
                            weakMessage: l10n.passwordNeedsLetterNumber,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GlassTextField(
                          label: l10n.confirmPassword,
                          controller: _confirmController,
                          prefixIcon: Icons.lock_reset_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => Validators.confirmPassword(
                            value,
                            _passwordController.text,
                            emptyMessage: l10n.fieldRequired,
                            mismatchMessage: l10n.passwordMismatch,
                          ),
                        ),
                        const SizedBox(height: 22),
                        GlassButton(
                          label: l10n.resetPassword,
                          icon: Icons.save_rounded,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
