import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// Kartu kaca: BackdropFilter blur + isi transparan + border putih tipis.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.borderRadius,
    this.blur,
    this.onTap,
    this.accent = false,
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final double? blur;
  final VoidCallback? onTap;

  /// True untuk kartu bergradasi aksen (ungu-biru-pink).
  final bool accent;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final glass = GlassTheme.of(context);
    final radius = borderRadius ?? BorderRadius.circular(glass.radius);
    final sigma = blur ?? glass.blurSigma;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: glass.shadowColor,
            blurRadius: 26,
            offset: const Offset(0, 12),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: accent
                      ? glass.accentGradient
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [glass.glassColorStrong, glass.glassColor],
                        ),
                  border: Border.all(color: glass.borderColor, width: 1.2),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
