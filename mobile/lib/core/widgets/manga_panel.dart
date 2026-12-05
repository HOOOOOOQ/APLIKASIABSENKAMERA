import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/glass_theme.dart';
import 'screentone_background.dart';

/// Panel bergaya halaman manga: garis tinta tebal, bayangan keras, dan
/// kotak caption kuning.
class MangaPanel extends StatelessWidget {
  const MangaPanel({
    super.key,
    required this.child,
    this.caption,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.angle = 0,
    this.borderWidth = 2.4,
    this.onTap,
    this.screentone = true,
  });

  final Widget child;
  final String? caption;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  /// Kemiringan panel (radian) untuk kesan dinamis.
  final double angle;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool screentone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);

    Widget panel = Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colorScheme.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: glass.inkColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: glass.inkColor,
            offset: const Offset(5, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            if (screentone)
              Positioned(
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: ScreentoneBackground(
                    size: const Size(110, 80),
                    dotColor: glass.inkColor.withValues(alpha: 0.12),
                    focal: Alignment.bottomRight,
                    spacing: 10,
                    maxRadius: 2.4,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      panel = Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, child: panel),
      );
    }

    return Transform.rotate(
      angle: angle,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          panel,
          if (caption != null)
            Positioned(
              top: -13,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: glass.captionColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: glass.inkColor, width: 2),
                ),
                child: Text(
                  caption!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
