import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/glass_theme.dart';

/// Numpad bundar bergaya kaca untuk memasukkan PIN.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final keys = <Object>[1, 2, 3, 4, 5, 6, 7, 8, 9, '', 0, 'back'];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        children: keys.map((key) {
          if (key == '') return const SizedBox.shrink();
          if (key == 'back') {
            return _PadButton(
              enabled: enabled,
              onTap: onBackspace,
              semanticLabel: 'Hapus',
              child: const Icon(Icons.backspace_outlined, size: 22),
            );
          }
          return _PadButton(
            enabled: enabled,
            onTap: () => onDigit(key as int),
            semanticLabel: '$key',
            child: Text(
              '$key',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    required this.child,
    required this.onTap,
    required this.semanticLabel,
    required this.enabled,
  });

  final Widget child;
  final VoidCallback onTap;
  final String semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.of(context);

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [glass.glassColorStrong, glass.glassColor],
                  ),
                  border: Border.all(color: glass.borderColor, width: 1.2),
                ),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator titik-titik PIN (terisi sesuai jumlah digit).
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    this.total = 6,
    this.hasError = false,
  });

  final int length;
  final int total;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    final fill = hasError ? theme.colorScheme.error : AppColors.violet;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (index) {
        final filled = index < length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.symmetric(horizontal: 7),
          width: filled ? 18 : 14,
          height: filled ? 18 : 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? fill : Colors.transparent,
            border: Border.all(
              color: filled ? fill : glass.inkColor.withValues(alpha: 0.55),
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}
