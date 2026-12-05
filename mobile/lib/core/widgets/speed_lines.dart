import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Garis-garis fokus (speed lines) khas manga yang mengarah ke tengah.
class SpeedLines extends StatelessWidget {
  const SpeedLines({
    super.key,
    this.child,
    this.color = Colors.black,
    this.opacity = 0.18,
    this.lineCount = 64,
    this.innerRadiusFactor = 0.5,
    this.seed = 7,
    this.progress = 1,
  });

  final Widget? child;
  final Color color;
  final double opacity;
  final int lineCount;

  /// Seberapa dekat garis mencapai tengah (0 = hanya di tepi, 1 = ke tengah).
  final double innerRadiusFactor;
  final int seed;

  /// Progres animasi 0..1 (garis bergerak dari tepi ke tengah).
  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SpeedLinesPainter(
        color: color,
        opacity: opacity,
        lineCount: lineCount,
        innerRadiusFactor: innerRadiusFactor,
        seed: seed,
        progress: progress,
      ),
      child: child,
    );
  }
}

class _SpeedLinesPainter extends CustomPainter {
  const _SpeedLinesPainter({
    required this.color,
    required this.opacity,
    required this.lineCount,
    required this.innerRadiusFactor,
    required this.seed,
    required this.progress,
  });

  final Color color;
  final double opacity;
  final int lineCount;
  final double innerRadiusFactor;
  final int seed;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0) return;
    final random = math.Random(seed);
    final center = size.center(Offset.zero);
    final outer = size.longestSide * 0.8;
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < lineCount; i++) {
      final angle = (i / lineCount) * 2 * math.pi + random.nextDouble() * 0.08;
      final jitter = random.nextDouble() * 0.25;
      final inner =
          outer * (1 - (1 - innerRadiusFactor - jitter) * progress.clamp(0.0, 1.0));
      final halfWidth = 0.004 + random.nextDouble() * 0.012;

      final path = Path()
        ..moveTo(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        )
        ..lineTo(
          center.dx + math.cos(angle - halfWidth) * outer,
          center.dy + math.sin(angle - halfWidth) * outer,
        )
        ..lineTo(
          center.dx + math.cos(angle + halfWidth) * outer,
          center.dy + math.sin(angle + halfWidth) * outer,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedLinesPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.lineCount != lineCount ||
        oldDelegate.innerRadiusFactor != innerRadiusFactor ||
        oldDelegate.seed != seed ||
        oldDelegate.progress != progress;
  }
}
