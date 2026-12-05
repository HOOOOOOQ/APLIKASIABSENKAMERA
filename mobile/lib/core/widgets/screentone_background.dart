import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Latar screentone: kumpulan titik halftone bergaya cetak manga.
class ScreentoneBackground extends StatelessWidget {
  const ScreentoneBackground({
    super.key,
    this.child,
    this.dotColor = const Color(0x337C4DFF),
    this.spacing = 16,
    this.maxRadius = 2.8,
    this.focal = Alignment.topRight,
    this.size,
  });

  final Widget? child;
  final Color dotColor;
  final double spacing;
  final double maxRadius;

  /// Titik terbesar berada di sisi [focal], mengecil ke arah sebaliknya.
  final Alignment focal;

  /// Ukuran area gambar bila tidak ada [child].
  final Size? size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size ?? Size.zero,
      painter: _ScreentonePainter(
        dotColor: dotColor,
        spacing: spacing,
        maxRadius: maxRadius,
        focal: focal,
      ),
      child: child,
    );
  }
}

class _ScreentonePainter extends CustomPainter {
  const _ScreentonePainter({
    required this.dotColor,
    required this.spacing,
    required this.maxRadius,
    required this.focal,
  });

  final Color dotColor;
  final double spacing;
  final double maxRadius;
  final Alignment focal;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    final focalPoint = focal.alongSize(size);
    final maxDistance = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    final rows = (size.height / spacing).ceil() + 1;
    final cols = (size.width / spacing).ceil() + 1;

    for (var row = 0; row < rows; row++) {
      final y = row * spacing;
      final offsetX = row.isOdd ? spacing / 2 : 0.0;
      for (var col = 0; col < cols; col++) {
        final x = col * spacing + offsetX;
        final distance = (Offset(x, y) - focalPoint).distance;
        final t = 1 - (distance / maxDistance).clamp(0.0, 1.0);
        final radius = maxRadius * t * t;
        if (radius < 0.4) continue;
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScreentonePainter oldDelegate) {
    return oldDelegate.dotColor != dotColor ||
        oldDelegate.spacing != spacing ||
        oldDelegate.maxRadius != maxRadius ||
        oldDelegate.focal != focal;
  }
}
