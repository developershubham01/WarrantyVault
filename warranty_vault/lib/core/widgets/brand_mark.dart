import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Custom painted brand mark: a shield with a check, drawn in the accent
/// color (docs/04: "simple custom line illustration, not stock AI art").
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 56,
    this.color,
    this.showWordmark = false,
  });

  final double size;
  final Color? color;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final markColor = color ?? c.accent;
    final mark = CustomPaint(
      size: Size.square(size),
      painter: _ShieldPainter(markColor),
    );
    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Text(
          'WarrantyVault',
          style: AppTypography.label(markColor).copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shield = Path()
      ..moveTo(w * 0.5, h * 0.04)
      ..cubicTo(w * 0.72, h * 0.14, w * 0.86, h * 0.18, w * 0.9, h * 0.2)
      ..cubicTo(w * 0.9, h * 0.52, w * 0.82, h * 0.78, w * 0.5, h * 0.96)
      ..cubicTo(w * 0.18, h * 0.78, w * 0.1, h * 0.52, w * 0.1, h * 0.2)
      ..cubicTo(w * 0.14, h * 0.18, w * 0.28, h * 0.14, w * 0.5, h * 0.04)
      ..close();

    final fill = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    canvas.drawPath(shield, fill);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(shield, stroke);

    final check = Path()
      ..moveTo(w * 0.33, h * 0.47)
      ..lineTo(w * 0.45, h * 0.6)
      ..lineTo(w * 0.68, h * 0.34);
    canvas.drawPath(check, stroke);
  }

  @override
  bool shouldRepaint(covariant _ShieldPainter oldDelegate) =>
      oldDelegate.color != color;
}
