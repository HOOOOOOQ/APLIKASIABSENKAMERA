import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_scaffold.dart';
import '../../../../core/widgets/mascot_widget.dart';
import '../providers/app_lock_controller.dart';
import '../widgets/pin_pad.dart';

/// Layar kunci: masukkan PIN 6 digit atau buka dengan biometrik.
class LockPage extends ConsumerStatefulWidget {
  const LockPage({super.key});

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  static const int _pinLength = 6;

  String _pin = '';
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    final lock = ref.read(appLockControllerProvider);
    if (!lock.biometricEnabled || !mounted) return;
    final l10n = AppLocalizations.of(context);
    await ref
        .read(appLockControllerProvider.notifier)
        .unlockWithBiometric(l10n.unlockReason);
  }

  void _onDigit(int digit) {
    if (_pin.length >= _pinLength) return;
    final next = '$_pin$digit';
    setState(() {
      _pin = next;
      _hasError = false;
    });
    if (next.length == _pinLength) _unlock(next);
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _unlock(String pin) async {
    final ok =
        await ref.read(appLockControllerProvider.notifier).unlockWithPin(pin);
    if (!mounted || ok) return;
    setState(() {
      _pin = '';
      _hasError = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockControllerProvider);

    return GlassScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MascotWidget(mood: MascotMood.surprised, size: 120),
                const SizedBox(height: 10),
                Text(
                  l10n.lockTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.lockSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                PinDots(length: _pin.length, hasError: _hasError),
                const SizedBox(height: 10),
                SizedBox(
                  height: 20,
                  child: _hasError
                      ? Text(
                          l10n.wrongPin,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.error),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                PinPad(
                  onDigit: _onDigit,
                  onBackspace: _onBackspace,
                  enabled: !lock.isAuthenticating,
                ),
                if (lock.biometricEnabled) ...[
                  const SizedBox(height: 20),
                  GlassButton(
                    label: l10n.unlockWithBiometric,
                    icon: Icons.fingerprint_rounded,
                    variant: GlassButtonVariant.secondary,
                    isLoading: lock.isAuthenticating,
                    onPressed: lock.isAuthenticating ? null : _tryBiometric,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
