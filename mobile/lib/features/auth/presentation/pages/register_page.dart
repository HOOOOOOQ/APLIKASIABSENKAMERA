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

/// Halaman registrasi akun baru (email + password).
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final failure = await ref.read(authControllerProvider.notifier).register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (failure != null) {
      showErrorToast(mounted ? context : null, failure.message);
      return;
    }
    showSuccessBurst('PING!');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.register),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const MascotWidget(mood: MascotMood.surprised, size: 110),
                const SizedBox(height: 16),
                GlassCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.registerTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.registerSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 22),
                        GlassTextField(
                          label: l10n.fullName,
                          controller: _nameController,
                          prefixIcon: Icons.badge_outlined,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          validator: (value) => Validators.required(
                            value,
                            message: l10n.fieldRequired,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GlassTextField(
                          label: l10n.email,
                          controller: _emailController,
                          hintText: l10n.emailHint,
                          prefixIcon: Icons.alternate_email_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: (value) => Validators.email(
                            value,
                            emptyMessage: l10n.fieldRequired,
                            invalidMessage: l10n.emailInvalid,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GlassTextField(
                          label: l10n.password,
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
                          label: l10n.register,
                          icon: Icons.person_add_alt_1_rounded,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.haveAccount, style: theme.textTheme.bodyMedium),
                    TextButton(
                      onPressed: isSubmitting ? null : context.pop,
                      child: Text(l10n.login),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
