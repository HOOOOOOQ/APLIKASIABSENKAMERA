import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../providers/auth_providers.dart';

/// Formulir ganti kata sandi sendiri (`PUT /users/me/password`).
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = await ref.read(authControllerProvider.notifier).changePassword(
          currentPassword: _currentController.text,
          newPassword: _newController.text,
        );

    if (!mounted) return;
    final failure = result.failure;
    if (failure != null) {
      showErrorToast(context, failure.message);
      return;
    }

    final revoked = result.revokedSessions;
    showSuccessToast(
      context,
      revoked > 0
          ? '${l10n.passwordChanged}. ${l10n.passwordChangedRevoked(revoked)}'
          : l10n.passwordChanged,
    );
    await Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.changePassword),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.changePasswordDesc,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                GlassCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassTextField(
                          label: l10n.currentPassword,
                          hintText: l10n.currentPasswordHint,
                          controller: _currentController,
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                        ),
                        const SizedBox(height: 16),
                        GlassTextField(
                          label: l10n.newPassword,
                          hintText: l10n.passwordHint,
                          controller: _newController,
                          prefixIcon: Icons.lock_reset_rounded,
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
                        const SizedBox(height: 16),
                        GlassTextField(
                          label: l10n.confirmPassword,
                          controller: _confirmController,
                          prefixIcon: Icons.lock_clock_outlined,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => Validators.confirmPassword(
                            value,
                            _newController.text,
                            emptyMessage: l10n.fieldRequired,
                            mismatchMessage: l10n.passwordMismatch,
                          ),
                        ),
                        const SizedBox(height: 24),
                        GlassButton(
                          label: l10n.save,
                          icon: Icons.save_outlined,
                          isLoading: isSubmitting,
                          onPressed: _submit,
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
