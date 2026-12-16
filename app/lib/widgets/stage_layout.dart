import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../l10n/arangam_strings.dart';
import '../services/meeting_controller.dart';
import '../theme/arangam_theme.dart';
import 'organic_video_tile.dart';

/// Original Arangam "Stage" layout:
/// - Elevated Stage area at the top featuring speakers (with spotlight enlargement).
/// - Soft curved amphitheater Audience row below (parabolic arc offset & tilt).
class ArangamStageLayout extends StatelessWidget {
  final MeetingController controller;
  final void Function(Participant participant)? onParticipantLongPress;

  const ArangamStageLayout({
    super.key,
    required this.controller,
    this.onParticipantLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final stage = controller.stageParticipants;
    final audience = controller.audienceParticipants;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Raised Stage Area
        Expanded(
          flex: audience.isEmpty ? 10 : 7,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(36),
                topRight: Radius.circular(36),
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              gradient: RadialGradient(
                center: const Alignment(0, -0.7),
                radius: 1.25,
                colors: isDark
                    ? [
                        ArangamColors.deepMaroon.withValues(alpha: 0.45),
                        ArangamColors.maroonSurface.withValues(alpha: 0.65),
                      ]
                    : [
                        ArangamColors.templeGold.withValues(alpha: 0.16),
                        ArangamColors.creamSoft.withValues(alpha: 0.9),
                      ],
              ),
              border: Border.all(
                color: ArangamColors.templeGold.withValues(alpha: 0.34),
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                // Subtle golden stage proscenium header
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: ArangamColors.templeGold.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${s.onStageLabel.toUpperCase()} (${stage.length})',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? ArangamColors.templeGold
                                : ArangamColors.deepMaroon,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: stage.isEmpty
                      ? Center(
                          child: Text(
                            s.waitingForSpeakers,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      : _buildStageTiles(context, stage),
                ),
              ],
            ),
          ),
        ),

        // Soft Curved Audience Row
        if (audience.isNotEmpty)
          SizedBox(
            height: 158,
            child: Column(
              children: [
                Text(
                  '${s.audienceLabel.toUpperCase()} (${audience.length})',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? ArangamColors.cream.withValues(alpha: 0.65)
                            : ArangamColors.inkDark.withValues(alpha: 0.65),
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _CurvedAudienceRow(
                    participants: audience,
                    controller: controller,
                    onLongPress: onParticipantLongPress,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildStageTiles(BuildContext context, List<Participant> stage) {
    final spotlightId = controller.spotlightIdentity;
    final hasSpotlight = spotlightId != null &&
        stage.any((p) => p.identity == spotlightId) &&
        stage.length > 1;

    if (hasSpotlight) {
      final featured = stage.firstWhere((p) => p.identity == spotlightId);
      final others = stage.where((p) => p.identity != spotlightId).toList();
      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 720;
          if (wide) {
            return Row(
              children: [
                Expanded(flex: 3, child: _tileFor(featured)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 210,
                  child: ListView.separated(
                    itemCount: others.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => SizedBox(
                      height: 132,
                      child: _tileFor(others[i], compact: true),
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              Expanded(flex: 3, child: _tileFor(featured)),
              const SizedBox(height: 10),
              SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: others.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(
                    width: 150,
                    child: _tileFor(others[i], compact: true),
                  ),
                ),
              ),
            ],
          );
        },
      );
    }

    if (stage.length == 1) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: _tileFor(stage.first),
        ),
      );
    }

    if (stage.length == 2) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 600;
          if (wide) {
            return Row(
              children: [
                Expanded(child: _tileFor(stage[0])),
                const SizedBox(width: 12),
                Expanded(child: _tileFor(stage[1])),
              ],
            );
          }
          return Column(
            children: [
              Expanded(child: _tileFor(stage[0])),
              const SizedBox(height: 10),
              Expanded(child: _tileFor(stage[1])),
            ],
          );
        },
      );
    }

    // 3+ speakers: organic responsive arrangement with flexible widths
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 900
            ? 3
            : (constraints.maxWidth > 520 ? 2 : 1);
        final rows = (stage.length / cols).ceil();
        final tileWidth = (constraints.maxWidth - (cols - 1) * 12) / cols;
        final tileHeight =
            math.max(150.0, (constraints.maxHeight - (rows - 1) * 12) / rows);

        return SingleChildScrollView(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: stage
                .map(
                  (p) => SizedBox(
                    width: tileWidth,
                    height: tileHeight,
                    child: _tileFor(p),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  Widget _tileFor(Participant p, {bool compact = false}) {
    return OrganicVideoTile(
      participant: p,
      isLocal: p == controller.room?.localParticipant,
      isSpeaking: controller.isParticipantSpeaking(p),
      isHost: controller.isParticipantHost(p),
      isSpotlight: controller.spotlightIdentity == p.identity,
      handRaised: controller.isParticipantHandRaised(p),
      compact: compact,
      onLongPress:
          onParticipantLongPress != null ? () => onParticipantLongPress!(p) : null,
    );
  }
}

/// Renders audience tiles along a soft amphitheater curve instead of a flat grid.
class _CurvedAudienceRow extends StatelessWidget {
  final List<Participant> participants;
  final MeetingController controller;
  final void Function(Participant)? onLongPress;

  const _CurvedAudienceRow({
    required this.participants,
    required this.controller,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(participants.length, (index) {
            final p = participants[index];
            final mid = (participants.length - 1) / 2.0;
            final norm = participants.length <= 1
                ? 0.0
                : ((index - mid) / math.max(1.0, mid)).clamp(-1.0, 1.0);
            // Gentle parabolic arc: center seats sit slightly lower like a sabha curve
            final dy = (1.0 - norm * norm) * 12.0;
            final angle = -norm * 0.045;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform.rotate(
                  angle: angle,
                  child: SizedBox(
                    width: 132,
                    height: 102,
                    child: OrganicVideoTile(
                      participant: p,
                      isLocal: p == controller.room?.localParticipant,
                      isSpeaking: controller.isParticipantSpeaking(p),
                      isHost: controller.isParticipantHost(p),
                      isSpotlight: controller.spotlightIdentity == p.identity,
                      handRaised: controller.isParticipantHandRaised(p),
                      compact: true,
                      onLongPress:
                          onLongPress != null ? () => onLongPress!(p) : null,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
