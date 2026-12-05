import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/glass_theme.dart';

/// Ledakan onomatopoeia bergaya manga ("DOKI!", "PING!", "SUGOI!").
class OnomatopoeiaBurst extends StatefulWidget {
  const OnomatopoeiaBurst({
    super.key,
    required this.text,
    this.color = AppColors.amber,
    this.size = 230,
  });

  final String text;
  final Color color;
  final double size;

  @override
  State<OnomatopoeiaBurst> createState() => _OnomatopoeiaBurstState();
}

class _OnomatopoeiaBurstState extends State<OnomatopoeiaBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.elasticOut,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.2),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = GlassTheme.of(context).inkColor;
    final baseStyle = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 76,
      letterSpacing: 2,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Opacity(
          opacity: _fade.value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: _scale.value,
            child: Transform.rotate(
              angle: -0.14,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: Size.square(widget.size),
                      painter: _BurstPainter(color: widget.color, ink: ink),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(34),
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Stack(
                          children: [
                            Text(
                              widget.text,
                              style: baseStyle.copyWith(
                                foreground: Paint()
                                  ..style = PaintingStyle.stroke
                                  ..strokeWidth = 10
                                  ..color = ink,
                              ),
                            ),
                            Text(
                              widget.text,
                              style: baseStyle.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.color, required this.ink});

  final Color color;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.74;
    const spikes = 14;
    final random = math.Random(11);

    final path = Path();
    for (var i = 0; i < spikes * 2; i++) {
      final angle = (i / (spikes * 2)) * 2 * math.pi;
      final radius = i.isEven
          ? outer * (0.92 + random.nextDouble() * 0.08)
          : inner * (0.9 + random.nextDouble() * 0.14);
      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();

    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeJoin = StrokeJoin.miter,
      );
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.ink != ink;
}

/// Menampilkan [OnomatopoeiaBurst] di atas seluruh layar selama sesaat.
void showOnomatopoeia(
  BuildContext context, {
  required String text,
  Color color = AppColors.amber,
  Duration duration = const Duration(milliseconds: 1500),
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: IgnorePointer(
        child: Center(child: OnomatopoeiaBurst(text: text, color: color)),
      ),
    ),
  );
  overlay.insert(entry);
  Future<void>.delayed(duration, () {
    if (entry.mounted) entry.remove();
  });
}
