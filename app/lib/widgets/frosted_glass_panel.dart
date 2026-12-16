import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/arangam_theme.dart';

/// Frosted-glass surface used for Arangam controls, chat, participant drawers, and cards.
class FrostedGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tint;

  const FrostedGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 16,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = tint ??
        (isDark
            ? ArangamColors.maroonDark.withValues(alpha: 0.62)
            : ArangamColors.creamSoft.withValues(alpha: 0.76));
    final borderColor = isDark
        ? ArangamColors.templeGold.withValues(alpha: 0.30)
        : ArangamColors.deepMaroon.withValues(alpha: 0.18);

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: borderRadius,
            border: Border.all(color: borderColor, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.10),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
