import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/app_overlay.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../providers/auth_providers.dart';
import '../widgets/otp_input.dart';

/// Langkah 2 lupa password: masukkan 6 digit OTP.
class VerifyOtpPage extends ConsumerStatefulWidget {
  const VerifyOtpPage({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyOtpPage> createState() => _VerifyOtpPageState();
}

class _VerifyOtpPageState extends ConsumerState<VerifyOtpPage> {
  final _otpKey = GlobalKey<OtpInputState>();
  Timer? _countdownTimer;
  int _secondsLeft = 60;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _secondsLeft = 60);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _verify(String otp) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(authControllerProvider.notifier)
        .verifyPasswordOtp(email: widget.email, otp: otp);

    if (result.failure != null) {
      setState(() => _hasError = true);
      _otpKey.currentState?.clear();
      showErrorToast(mounted ? context : null, result.failure!.message);
      return;
    }

    final resetToken = result.resetToken;
    if (resetToken == null) return;
    showSuccessToast(mounted ? context : null, l10n.otpVerified);
    if (mounted) context.pushReplacement('/reset-password', extra: resetToken);
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordOtp(widget.email);
    if (result.failure != null) {
      showErrorToast(mounted ? context : null, result.failure!.message);
      return;
    }
    final debugOtp = result.debugOtp;
    showSuccessToast(
      mounted ? context : null,
      debugOtp == null
          ? l10n.otpSent
          : '${l10n.otpSent} • ${l10n.debugOtp}: $debugOtp',
    );
    _startCountdown();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      authControllerProvider.select((state) => state.isSubmitting),
    );

    return GlassScaffold(
      appBar: GlassAppBar(title: l10n.otpTitle),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const MascotWidget(mood: MascotMood.surprised, size: 100),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${l10n.otpSubtitle}\n${widget.email}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 22),
                      OtpInput(
                        key: _otpKey,
                        enabled: !isSubmitting,
                        hasError: _hasError,
                        onChanged: (_) {
                          if (_hasError) setState(() => _hasError = false);
                        },
                        onCompleted: _verify,
                      ),
                      const SizedBox(height: 22),
                      if (isSubmitting)
                        const Center(child: CircularProgressIndicator())
                      else
                        TextButton(
                          onPressed: _secondsLeft > 0 ? null : _resend,
                          child: Text(
                            _secondsLeft > 0
                                ? l10n.resendIn(_secondsLeft)
                                : l10n.resendOtp,
                          ),
                        ),
                    ],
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
