import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/arangam_strings.dart';
import '../theme/arangam_theme.dart';

/// Velvet maroon theatre curtains with temple-gold hems that part open when a
/// meeting begins and draw shut when leaving.
class ArangamCurtainOverlay extends StatelessWidget {
  /// 0.0 = fully closed, 1.0 = fully parted open.
  final Animation<double> progress;
  final String caption;

  const ArangamCurtainOverlay({
    super.key,
    required this.progress,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(progress.value.clamp(0.0, 1.0));
        if (t >= 0.999) return const SizedBox.shrink();

        return IgnorePointer(
          ignoring: t > 0.7,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final halfWidth = constraints.maxWidth / 2;
              final slide = halfWidth * t;

              return Stack(
                children: [
                  // Left curtain drape
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: -slide,
                    width: halfWidth + 12,
                    child: CustomPaint(
                      painter: _VelvetDrapePainter(isLeft: true),
                    ),
                  ),
                  // Right curtain drape
                  Positioned(
                    top: 0,
                    bottom: 0,
                    right: -slide,
                    width: halfWidth + 12,
                    child: CustomPaint(
                      painter: _VelvetDrapePainter(isLeft: false),
                    ),
                  ),
                  // Center emblem that fades out as curtains part
                  if (t < 0.65)
                    Center(
                      child: Opacity(
                        opacity: (1.0 - (t / 0.65)).clamp(0.0, 1.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ArangamColors.obsidianMaroon
                                    .withValues(alpha: 0.75),
                                border: Border.all(
                                  color: ArangamColors.templeGold,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.theater_comedy_rounded,
                                size: 36,
                                color: ArangamColors.templeGold,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'ARANGAM • அரங்கம்',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: ArangamColors.templeGold,
                                    letterSpacing: 2.2,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              caption,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: ArangamColors.cream
                                        .withValues(alpha: 0.85),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _VelvetDrapePainter extends CustomPainter {
  final bool isLeft;

  const _VelvetDrapePainter({required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF47121D),
          ArangamColors.deepMaroon,
          Color(0xFF330B14),
        ],
      ).createShader(rect);

    canvas.drawRect(rect, basePaint);

    // Soft vertical velvet folds
    const folds = 6;
    final foldW = size.width / folds;
    for (int i = 0; i < folds; i++) {
      final foldRect = Rect.fromLTWH(i * foldW, 0, foldW, size.height);
      final foldPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.22),
            Colors.transparent,
            ArangamColors.templeGold.withValues(alpha: 0.06),
            Colors.black.withValues(alpha: 0.18),
          ],
        ).createShader(foldRect);
      canvas.drawRect(foldRect, foldPaint);
    }

    // Temple-gold inner hem trim
    final edgeX = isLeft ? size.width - 4 : 4.0;
    final hemPaint = Paint()
      ..color = ArangamColors.templeGold
      ..strokeWidth = 3.5;
    canvas.drawLine(Offset(edgeX, 0), Offset(edgeX, size.height), hemPaint);

    // Subtle gold scallop accent along the bottom
    final scallopPaint = Paint()
      ..color = ArangamColors.templeGold.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const arcW = 24.0;
    for (double x = 0; x < size.width; x += arcW) {
      canvas.drawArc(
        Rect.fromLTWH(x, size.height - 16, arcW, 14),
        0,
        math.pi,
        false,
        scallopPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VelvetDrapePainter oldDelegate) =>
      oldDelegate.isLeft != isLeft;
}
