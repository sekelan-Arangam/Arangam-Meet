import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/emoji_reaction.dart';
import '../theme/arangam_theme.dart';

/// Displays floating emoji reactions that drift upward with a gentle horizontal sway.
class FloatingReactionsOverlay extends StatelessWidget {
  final List<EmojiReaction> reactions;

  const FloatingReactionsOverlay({super.key, required this.reactions});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: reactions.map((reaction) {
              return _FloatingEmojiBubble(
                key: ValueKey(reaction.id),
                reaction: reaction,
                maxWidth: constraints.maxWidth,
                maxHeight: constraints.maxHeight,
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _FloatingEmojiBubble extends StatefulWidget {
  final EmojiReaction reaction;
  final double maxWidth;
  final double maxHeight;

  const _FloatingEmojiBubble({
    super.key,
    required this.reaction,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  State<_FloatingEmojiBubble> createState() => _FloatingEmojiBubbleState();
}

class _FloatingEmojiBubbleState extends State<_FloatingEmojiBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = _anim.value;
        final rise = Curves.easeOut.transform(t) * (widget.maxHeight * 0.55);
        final sway = math.sin(t * math.pi * 3) * 18;
        final opacity = t < 0.75 ? 1.0 : (1.0 - (t - 0.75) / 0.25).clamp(0.0, 1.0);
        final left = (widget.reaction.horizontalSlot * widget.maxWidth + sway)
            .clamp(12.0, math.max(12.0, widget.maxWidth - 96.0)).toDouble();

        return Positioned(
          left: left,
          bottom: 96 + rise,
          child: Opacity(
            opacity: opacity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.reaction.emoji,
                  style: const TextStyle(fontSize: 34),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: ArangamColors.obsidianMaroon.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.reaction.senderName,
                    style: const TextStyle(
                      color: ArangamColors.cream,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
