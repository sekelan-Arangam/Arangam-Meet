import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../l10n/arangam_strings.dart';
import '../services/meeting_controller.dart';
import '../theme/arangam_theme.dart';
import 'frosted_glass_panel.dart';

/// Frosted-glass Participants & Host Controls panel:
/// - Raised-hand stage request queue with Approve button
/// - On Stage & Audience lists
/// - Host moderation actions: Mute, Spotlight, Move to/from Stage, Remove
class ParticipantsPanel extends StatelessWidget {
  final MeetingController controller;
  final VoidCallback onClose;

  const ParticipantsPanel({
    super.key,
    required this.controller,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final requests = controller.raisedHandParticipants;
    final stage = controller.stageParticipants;
    final audience = controller.audienceParticipants;

    return FrostedGlassPanel(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.people_alt_rounded,
                size: 18,
                color: ArangamColors.templeGold,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${s.participants} (${controller.allParticipants.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const Divider(height: 16),
          Expanded(
            child: ListView(
              children: [
                if (controller.isHost && requests.isNotEmpty) ...[
                  _SectionHeader(
                    label: '${s.stageRequests} (${requests.length})',
                    highlight: true,
                  ),
                  const SizedBox(height: 6),
                  ...requests.map((p) => _RequestTile(
                        participant: p,
                        controller: controller,
                      )),
                  const SizedBox(height: 14),
                ],
                _SectionHeader(label: '${s.onStageLabel} (${stage.length})'),
                const SizedBox(height: 6),
                ...stage.map((p) => _ParticipantRow(
                      participant: p,
                      onStage: true,
                      controller: controller,
                    )),
                if (audience.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SectionHeader(
                    label: '${s.audienceLabel} (${audience.length})',
                  ),
                  const SizedBox(height: 6),
                  ...audience.map((p) => _ParticipantRow(
                        participant: p,
                        onStage: false,
                        controller: controller,
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final bool highlight;

  const _SectionHeader({required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: highlight
                ? ArangamColors.goldBright
                : ArangamColors.templeGold,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final Participant participant;
  final MeetingController controller;

  const _RequestTile({required this.participant, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final name =
        participant.name.isNotEmpty ? participant.name : participant.identity;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ArangamColors.templeGold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ArangamColors.templeGold.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.front_hand_rounded,
            size: 18,
            color: ArangamColors.goldBright,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: ArangamColors.templeGold,
              foregroundColor: ArangamColors.obsidianMaroon,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
            ),
            onPressed: () =>
                controller.hostSetStageStatus(participant, onStage: true),
            child: Text(
              s.approveToStage,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  final Participant participant;
  final bool onStage;
  final MeetingController controller;

  const _ParticipantRow({
    required this.participant,
    required this.onStage,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final isLocal = participant == controller.room?.localParticipant;
    final isSpotlight = controller.spotlightIdentity == participant.identity;
    final name =
        participant.name.isNotEmpty ? participant.name : participant.identity;
    final micOn = participant.isMicrophoneEnabled();

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: ArangamColors.deepMaroon,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            color: ArangamColors.cream,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      title: Text(
        isLocal ? '$name (${s.youLabel})' : name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
      subtitle: controller.isParticipantHost(participant)
          ? Text(
              s.hostBadge,
              style: const TextStyle(
                fontSize: 11,
                color: ArangamColors.templeGold,
              ),
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
            size: 16,
            color: micOn ? ArangamColors.success : ArangamColors.danger,
          ),
          if (controller.isHost)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 18),
              onSelected: (action) {
                switch (action) {
                  case 'mute':
                    controller.hostMuteParticipant(participant);
                    break;
                  case 'spotlight':
                    controller.hostToggleSpotlight(participant);
                    break;
                  case 'promote':
                    controller.hostSetStageStatus(participant, onStage: true);
                    break;
                  case 'demote':
                    controller.hostSetStageStatus(participant, onStage: false);
                    break;
                  case 'remove':
                    controller.hostRemoveParticipant(participant);
                    break;
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'spotlight',
                  child: Text(
                    isSpotlight ? s.clearSpotlight : s.spotlightParticipant,
                  ),
                ),
                if (!isLocal && onStage)
                  PopupMenuItem(
                    value: 'mute',
                    child: Text(s.muteParticipant),
                  ),
                if (!isLocal && onStage)
                  PopupMenuItem(
                    value: 'demote',
                    child: Text(s.removeFromStage),
                  ),
                if (!isLocal && !onStage)
                  PopupMenuItem(
                    value: 'promote',
                    child: Text(s.approveToStage),
                  ),
                if (!isLocal)
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(
                      s.removeParticipant,
                      style: const TextStyle(color: ArangamColors.danger),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
