import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/glass_theme.dart';

enum GlassButtonVariant { primary, secondary, danger, success }

/// Tombol kaca dengan gradasi, state loading, dan ripple.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.isLoading = false,
    this.variant = GlassButtonVariant.primary,
    this.expand = true,
    this.height = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 22),
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Widget kustom di kiri label (diprioritaskan di atas [icon]).
  final Widget? leading;
  final bool isLoading;
  final GlassButtonVariant variant;
  final bool expand;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    final enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(glass.radius - 6);
    final outline = Colors.white.withValues(alpha: 0.35);

    final (gradient, foreground, border) = switch (variant) {
      GlassButtonVariant.primary => (
          glass.accentGradient,
          Colors.white,
          outline,
        ),
      GlassButtonVariant.secondary => (
          LinearGradient(colors: [glass.glassColorStrong, glass.glassColor]),
          theme.colorScheme.onSurface,
          glass.borderColor,
        ),
      GlassButtonVariant.danger => (
          const LinearGradient(colors: [AppColors.danger, AppColors.pink]),
          Colors.white,
          outline,
        ),
      GlassButtonVariant.success => (
          const LinearGradient(colors: [AppColors.mint, AppColors.blue]),
          Colors.white,
          outline,
        ),
    };

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: foreground,
            ),
          )
        else if (leading != null)
          leading!
        else if (icon != null)
          Icon(icon, size: 20, color: foreground),
        if (isLoading || leading != null || icon != null)
          const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: foreground,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.55,
        duration: const Duration(milliseconds: 180),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: glass.shadowColor,
                blurRadius: 18,
                offset: const Offset(0, 8),
                spreadRadius: -4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled ? onPressed : null,
                  borderRadius: radius,
                  child: Container(
                    height: height,
                    padding: padding,
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: radius,
                      border: Border.all(color: border, width: 1.1),
                    ),
                    child: Center(child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
