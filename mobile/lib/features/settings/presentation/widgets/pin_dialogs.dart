import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_text_field.dart';
import '../../../lock/presentation/providers/app_lock_controller.dart';

/// Dialog pembuatan PIN saat mengaktifkan kunci aplikasi.
class PinSetupDialog extends ConsumerStatefulWidget {
  const PinSetupDialog({super.key});

  @override
  ConsumerState<PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends ConsumerState<PinSetupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _useBiometric = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    final lock = ref.read(appLockControllerProvider);
    await ref.read(appLockControllerProvider.notifier).enable(
          pin: _pinController.text,
          useBiometric: _useBiometric && lock.biometricAvailable,
        );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockControllerProvider);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.pinSetupTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.pinSetupDesc,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          GlassTextField(
            label: l10n.pin,
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            maxLength: 6,
            prefixIcon: Icons.pin_outlined,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) =>
                Validators.pin(value, message: l10n.pinInvalid),
          ),
          const SizedBox(height: 12),
          GlassTextField(
            label: l10n.pinConfirm,
            controller: _confirmController,
            obscureText: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            prefixIcon: Icons.pin_outlined,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onFieldSubmitted: (_) => _save(),
            validator: (value) => value != _pinController.text
                ? l10n.pinMismatch
                : Validators.pin(value, message: l10n.pinInvalid),
          ),
          const SizedBox(height: 8),
          if (lock.biometricAvailable)
            SwitchListTile(
              value: _useBiometric,
              onChanged: (value) => setState(() => _useBiometric = value),
              title: Text(l10n.useBiometric, style: theme.textTheme.bodyMedium),
              contentPadding: EdgeInsets.zero,
            )
          else
            Text(
              l10n.biometricUnavailable,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  label: l10n.cancel,
                  variant: GlassButtonVariant.secondary,
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton(
                  label: l10n.save,
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi PIN saat mematikan kunci aplikasi.
class DisableLockDialog extends ConsumerStatefulWidget {
  const DisableLockDialog({super.key});

  @override
  ConsumerState<DisableLockDialog> createState() => _DisableLockDialogState();
}

class _DisableLockDialogState extends ConsumerState<DisableLockDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  bool _isSaving = false;
  bool _hasError = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _hasError = false;
    });
    final ok = await ref
        .read(appLockControllerProvider.notifier)
        .disable(_pinController.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _isSaving = false;
      _hasError = true;
    });
    _pinController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.disableLockTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.disableLockDesc,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          GlassTextField(
            label: l10n.currentPin,
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            prefixIcon: Icons.pin_outlined,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onFieldSubmitted: (_) => _confirm(),
            validator: (value) =>
                Validators.pin(value, message: l10n.pinInvalid),
          ),
          if (_hasError) ...[
            const SizedBox(height: 6),
            Text(
              l10n.wrongPin,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  label: l10n.cancel,
                  variant: GlassButtonVariant.secondary,
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton(
                  label: l10n.ok,
                  variant: GlassButtonVariant.danger,
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _confirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
