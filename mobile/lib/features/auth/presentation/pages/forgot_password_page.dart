import 'dart:async';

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

/// Langkah 1 lupa password: minta kode OTP ke email.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() =>
      _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailController.text.trim();
    final l10n = AppLocalizations.of(context);

    final result = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordOtp(email);

    if (result.failure != null) {
      showErrorToast(mounted ? context : null, result.failure!.message);
      return;
    }

    final debugOtp = result.debugOtp;
    final message = debugOtp == null
        ? l10n.otpSent
        : '${l10n.otpSent} • ${l10n.debugOtp}: $debugOtp';
    showSuccessToast(mounted ? context : null, message);
    if (mounted) unawaited(context.push('/verify-otp', extra: email));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.forgotTitle),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const MascotWidget(mood: MascotMood.sad, size: 110),
                const SizedBox(height: 16),
                GlassCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.forgotSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 22),
                        GlassTextField(
                          label: l10n.email,
                          controller: _emailController,
                          hintText: l10n.emailHint,
                          prefixIcon: Icons.alternate_email_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.email],
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) => Validators.email(
                            value,
                            emptyMessage: l10n.fieldRequired,
                            invalidMessage: l10n.emailInvalid,
                          ),
                        ),
                        const SizedBox(height: 22),
                        GlassButton(
                          label: l10n.sendOtp,
                          icon: Icons.mark_email_read_outlined,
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
