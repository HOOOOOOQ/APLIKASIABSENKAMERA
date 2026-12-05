import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/glass_theme.dart';
import 'screentone_background.dart';
import 'speed_lines.dart';

/// Scaffold dengan latar gradasi ungu-biru-pink, blob cahaya, dan screentone.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.showSpeedLines = false,
    this.safeArea = true,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool showSpeedLines;
  final bool safeArea;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      extendBodyBehindAppBar: true,
      extendBody: true,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: glass.backgroundGradient)),
          ),
          const Positioned(
            top: -90,
            left: -70,
            child: GlowBlob(color: AppColors.violet, size: 280),
          ),
          const Positioned(
            bottom: -110,
            right: -50,
            child: GlowBlob(color: AppColors.pink, size: 300),
          ),
          const Positioned(
            top: 240,
            right: -90,
            child: GlowBlob(color: AppColors.blue, size: 240),
          ),
          Positioned.fill(
            child: ScreentoneBackground(dotColor: glass.screentoneColor),
          ),
          if (showSpeedLines)
            Positioned.fill(
              child: SpeedLines(
                color: glass.inkColor,
                opacity: 0.06,
                innerRadiusFactor: 0.45,
              ),
            ),
          if (safeArea) SafeArea(child: body) else body,
        ],
      ),
    );
  }
}

/// Lingkaran cahaya lembut di belakang konten.
class GlowBlob extends StatelessWidget {
  const GlowBlob({
    super.key,
    required this.color,
    this.size = 240,
    this.opacity = 0.38,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
