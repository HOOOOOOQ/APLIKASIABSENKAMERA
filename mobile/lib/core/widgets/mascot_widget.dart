import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum MascotMood { happy, sad, surprised }

/// Maskot chibi SmartAbsen. Aset ada di `assets/mascot/`.
class MascotWidget extends StatelessWidget {
  const MascotWidget({
    super.key,
    this.mood = MascotMood.happy,
    this.size = 160,
    this.animate = true,
  });

  final MascotMood mood;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/mascot/mascot_${mood.name}.png',
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) =>
          _MascotFallback(size: size, mood: mood),
    );
    if (!animate) return image;
    return _FloatingMascot(child: image);
  }
}

/// Animasi mengambang naik-turun pelan.
class _FloatingMascot extends StatefulWidget {
  const _FloatingMascot({required this.child});

  final Widget child;

  @override
  State<_FloatingMascot> createState() => _FloatingMascotState();
}

class _FloatingMascotState extends State<_FloatingMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  late final Animation<double> _offset = Tween<double>(
    begin: 0,
    end: -8,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _offset.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Wajah chibi sederhana yang digambar dengan canvas — dipakai bila aset
/// maskot gagal dimuat.
class _MascotFallback extends StatelessWidget {
  const _MascotFallback({required this.size, required this.mood});

  final double size;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ChibiFacePainter(mood: mood)),
    );
  }
}

class _ChibiFacePainter extends CustomPainter {
  const _ChibiFacePainter({required this.mood});

  final MascotMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.9;

    // Rambut (belakang) + wajah
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF1F1B2E));
    canvas.drawCircle(
      center + Offset(0, r * 0.1),
      r * 0.82,
      Paint()..color = const Color(0xFFFFE0CC),
    );

    // Mata
    final eyePaint = Paint()..color = AppColors.ink;
    final eyeY = center.dy + r * 0.08;
    for (final dx in [-r * 0.32, r * 0.32]) {
      canvas.drawCircle(Offset(center.dx + dx, eyeY), r * 0.13, eyePaint);
      canvas.drawCircle(
        Offset(center.dx + dx + r * 0.04, eyeY - r * 0.05),
        r * 0.045,
        Paint()..color = Colors.white,
      );
    }

    // Pipi merona
    final blush = Paint()..color = AppColors.pink.withValues(alpha: 0.45);
    for (final dx in [-r * 0.5, r * 0.5]) {
      canvas.drawCircle(Offset(center.dx + dx, eyeY + r * 0.22), r * 0.1, blush);
    }

    // Mulut sesuai mood
    final mouthPaint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.05
      ..strokeCap = StrokeCap.round;
    final mouthCenter = Offset(center.dx, eyeY + r * 0.3);
    switch (mood) {
      case MascotMood.happy:
        canvas.drawArc(
          Rect.fromCircle(center: mouthCenter, radius: r * 0.16),
          0.15,
          3.0,
          false,
          mouthPaint,
        );
      case MascotMood.sad:
        canvas.drawArc(
          Rect.fromCircle(
            center: mouthCenter + Offset(0, r * 0.14),
            radius: r * 0.16,
          ),
          3.3,
          2.7,
          false,
          mouthPaint,
        );
      case MascotMood.surprised:
        canvas.drawCircle(
          mouthCenter,
          r * 0.09,
          Paint()..color = AppColors.ink,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _ChibiFacePainter oldDelegate) =>
      oldDelegate.mood != mood;
}
