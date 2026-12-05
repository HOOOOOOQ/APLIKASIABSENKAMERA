import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../../../../core/widgets/speech_bubble.dart';
import '../providers/auth_providers.dart';
import '../widgets/google_logo.dart';

/// Halaman login: email/password + Google Sign-In.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final failure = await ref
        .read(authControllerProvider.notifier)
        .loginWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (failure != null) {
      showErrorToast(mounted ? context : null, failure.message);
      return;
    }
    showSuccessBurst('SUGOI!');
  }

  Future<void> _signInWithGoogle() async {
    final failure =
        await ref.read(authControllerProvider.notifier).loginWithGoogle();
    if (failure != null) {
      showErrorToast(mounted ? context : null, failure.message);
      return;
    }
    showSuccessBurst('SUGOI!');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const MascotWidget(mood: MascotMood.happy, size: 130),
                const SizedBox(height: 8),
                SpeechBubble(
                  child: Text(
                    l10n.mascotGreeting,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),
                GlassCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.loginTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.loginSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 22),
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
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => Validators.required(
                            value,
                            message: l10n.fieldRequired,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isSubmitting
                                ? null
                                : () => context.push('/forgot-password'),
                            child: Text(l10n.forgotPassword),
                          ),
                        ),
                        const SizedBox(height: 4),
                        GlassButton(
                          label: l10n.login,
                          icon: Icons.login_rounded,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting ? null : _submit,
                        ),
                        const SizedBox(height: 18),
                        OrDivider(label: l10n.or),
                        const SizedBox(height: 18),
                        GlassButton(
                          label: l10n.signInWithGoogle,
                          variant: GlassButtonVariant.secondary,
                          isLoading: isSubmitting,
                          onPressed: isSubmitting ? null : _signInWithGoogle,
                          leading: const GoogleLogo(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.noAccount, style: theme.textTheme.bodyMedium),
                    TextButton(
                      onPressed: isSubmitting
                          ? null
                          : () => context.push('/register'),
                      child: Text(l10n.register),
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
