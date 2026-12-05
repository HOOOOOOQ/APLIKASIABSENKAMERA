import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

enum BubbleTail { none, left, right }

/// Balon ucapan bergaya komik dengan ekor di kiri/kanan.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    super.key,
    required this.child,
    this.tail = BubbleTail.left,
    this.color,
    this.borderColor,
    this.borderWidth = 2,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final Widget child;
  final BubbleTail tail;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  static const double _tailInset = 14;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = GlassTheme.of(context);
    final fill = color ?? theme.colorScheme.surface;
    final stroke = borderColor ?? glass.inkColor;
    final inset = tail == BubbleTail.none ? 0.0 : _tailInset;

    return CustomPaint(
      painter: _BubblePainter(
        tail: tail,
        fill: fill,
        stroke: stroke,
        borderWidth: borderWidth,
      ),
      child: Padding(
        padding: padding.add(
          EdgeInsets.only(
            left: tail == BubbleTail.left ? inset : 0,
            right: tail == BubbleTail.right ? inset : 0,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.tail,
    required this.fill,
    required this.stroke,
    required this.borderWidth,
  });

  final BubbleTail tail;
  final Color fill;
  final Color stroke;
  final double borderWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = tail == BubbleTail.none ? 0.0 : SpeechBubble._tailInset;
    final half = borderWidth / 2;
    final body = Rect.fromLTRB(
      inset + half,
      half,
      size.width - inset - half,
      size.height - half,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(16)));

    if (tail != BubbleTail.none) {
      final y = size.height * 0.58;
      final tailPath = Path();
      if (tail == BubbleTail.left) {
        tailPath
          ..moveTo(inset + 1, y - 9)
          ..lineTo(1, y + 10)
          ..lineTo(inset + 12, y + 9)
          ..close();
      } else {
        tailPath
          ..moveTo(size.width - inset - 1, y - 9)
          ..lineTo(size.width - 1, y + 10)
          ..lineTo(size.width - inset - 12, y + 9)
          ..close();
      }
      path.addPath(tailPath, Offset.zero);
    }

    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(covariant _BubblePainter oldDelegate) {
    return oldDelegate.tail != tail ||
        oldDelegate.fill != fill ||
        oldDelegate.stroke != stroke ||
        oldDelegate.borderWidth != borderWidth;
  }
}
