import 'package:flutter/material.dart';
import '../theme/arangam_theme.dart';

/// Draws a subtle, original Tamil pulli-kolam (dot & diamond-loop) border motif
/// around the edges of Arangam screens and stage panels.
class KolamBorderOverlay extends StatelessWidget {
  final Widget child;
  final double opacity;

  const KolamBorderOverlay({
    super.key,
    required this.child,
    this.opacity = 0.16,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strokeColor = isDark
        ? ArangamColors.templeGold.withValues(alpha: opacity)
        : ArangamColors.deepMaroon.withValues(alpha: opacity * 0.9);

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _KolamBorderPainter(color: strokeColor),
            ),
          ),
        ),
      ],
    );
  }
}

class _KolamBorderPainter extends CustomPainter {
  final Color color;

  const _KolamBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final dotPaint = Paint()
      ..color = color.withValues(alpha: (color.a * 1.35).clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;

    const double step = 28;
    const double margin = 10;

    // Top & bottom pulli-kolam frieze
    for (double x = margin + step; x < size.width - margin - step; x += step) {
      _drawKolamMotif(canvas, Offset(x, margin + 6), 5.5, linePaint, dotPaint);
      _drawKolamMotif(
        canvas,
        Offset(x, size.height - margin - 6),
        5.5,
        linePaint,
        dotPaint,
      );
    }

    // Subtle corner lotus-diamond medallions
    const double r = 14;
    _drawCornerMedallion(canvas, const Offset(margin + r, margin + r), r, linePaint, dotPaint);
    _drawCornerMedallion(canvas, Offset(size.width - margin - r, margin + r), r, linePaint, dotPaint);
    _drawCornerMedallion(canvas, Offset(margin + r, size.height - margin - r), r, linePaint, dotPaint);
    _drawCornerMedallion(
      canvas,
      Offset(size.width - margin - r, size.height - margin - r),
      r,
      linePaint,
      dotPaint,
    );
  }

  void _drawKolamMotif(
    Canvas canvas,
    Offset center,
    double radius,
    Paint linePaint,
    Paint dotPaint,
  ) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx + radius * 0.45, center.dy - radius * 0.45,
          center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx + radius * 0.45, center.dy + radius * 0.45,
          center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx - radius * 0.45, center.dy + radius * 0.45,
          center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx - radius * 0.45, center.dy - radius * 0.45,
          center.dx, center.dy - radius)
      ..close();

    canvas.drawPath(path, linePaint);
    canvas.drawCircle(center, 1.5, dotPaint);
  }

  void _drawCornerMedallion(
    Canvas canvas,
    Offset c,
    double r,
    Paint linePaint,
    Paint dotPaint,
  ) {
    canvas.drawCircle(c, r * 0.72, linePaint);
    _drawKolamMotif(canvas, c, r * 0.55, linePaint, dotPaint);
    canvas.drawCircle(Offset(c.dx - r * 0.55, c.dy), 1.4, dotPaint);
    canvas.drawCircle(Offset(c.dx + r * 0.55, c.dy), 1.4, dotPaint);
    canvas.drawCircle(Offset(c.dx, c.dy - r * 0.55), 1.4, dotPaint);
    canvas.drawCircle(Offset(c.dx, c.dy + r * 0.55), 1.4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _KolamBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
