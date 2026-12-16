import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import '../l10n/arangam_strings.dart';
import '../theme/arangam_theme.dart';

/// Rounded organic participant tile with an animated temple-gold active-speaker
/// glow ring, screen-share support, badges, and clean avatar fallback.
class OrganicVideoTile extends StatelessWidget {
  final Participant participant;
  final bool isLocal;
  final bool isSpeaking;
  final bool isHost;
  final bool isSpotlight;
  final bool handRaised;
  final bool compact;
  final VoidCallback? onLongPress;

  const OrganicVideoTile({
    super.key,
    required this.participant,
    required this.isLocal,
    required this.isSpeaking,
    required this.isHost,
    required this.isSpotlight,
    required this.handRaised,
    this.compact = false,
    this.onLongPress,
  });

  VideoTrack? _resolveVideoTrack() {
    // Prefer screen share track if active
    for (final pub in participant.videoTrackPublications) {
      if (pub.isScreenShare && pub.track != null && !pub.muted) {
        return pub.track as VideoTrack?;
      }
    }
    for (final pub in participant.videoTrackPublications) {
      if (!pub.isScreenShare && pub.track != null && !pub.muted) {
        return pub.track as VideoTrack?;
      }
    }
    return null;
  }

  bool _isScreenShareTrack(VideoTrack? track) {
    if (track == null) return false;
    return participant.videoTrackPublications.any(
      (p) => p.isScreenShare && p.track == track,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final videoTrack = _resolveVideoTrack();
    final isScreen = _isScreenShareTrack(videoTrack);
    final micMuted = !participant.isMicrophoneEnabled();
    final name = participant.name.isNotEmpty
        ? participant.name
        : participant.identity;

    // Signature Arangam organic asymmetric corner radius
    final organicRadius = compact
        ? const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(14),
            bottomLeft: Radius.circular(14),
            bottomRight: Radius.circular(22),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(30),
          );

    return GestureDetector(
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: organicRadius,
          border: Border.all(
            color: isSpeaking
                ? ArangamColors.goldBright
                : isSpotlight
                    ? ArangamColors.templeGold
                    : ArangamColors.templeGold.withValues(alpha: 0.28),
            width: isSpeaking ? 3.0 : (isSpotlight ? 2.2 : 1.2),
          ),
          boxShadow: [
            if (isSpeaking)
              BoxShadow(
                color: ArangamColors.templeGold.withValues(alpha: 0.55),
                blurRadius: 22,
                spreadRadius: 2,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: organicRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video stream or warm maroon/cream monogram avatar
              if (videoTrack != null)
                VideoTrackRenderer(
                  videoTrack,
                  fit: isScreen ? VideoViewFit.contain : VideoViewFit.cover,
                )
              else
                _AvatarBackdrop(name: name, compact: compact),

              // Top-left status badges (Host / Spotlight / Hand Raised)
              Positioned(
                top: compact ? 6 : 10,
                left: compact ? 6 : 10,
                child: Wrap(
                  spacing: 6,
                  children: [
                    if (isHost)
                      _BadgeChip(
                        icon: Icons.stars_rounded,
                        label: compact ? '' : s.hostBadge,
                        bg: ArangamColors.templeGold,
                        fg: ArangamColors.obsidianMaroon,
                      ),
                    if (isSpotlight)
                      _BadgeChip(
                        icon: Icons.auto_awesome_rounded,
                        label: compact ? '' : s.spotlightBadge,
                        bg: ArangamColors.deepMaroon,
                        fg: ArangamColors.cream,
                      ),
                    if (handRaised)
                      const _BadgeChip(
                        icon: Icons.front_hand_rounded,
                        label: '',
                        bg: ArangamColors.goldBright,
                        fg: ArangamColors.obsidianMaroon,
                      ),
                  ],
                ),
              ),

              // Bottom name pill & mic indicator
              Positioned(
                left: compact ? 6 : 10,
                right: compact ? 6 : 10,
                bottom: compact ? 6 : 10,
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 8 : 10,
                          vertical: compact ? 3 : 5,
                        ),
                        decoration: BoxDecoration(
                          color: ArangamColors.obsidianMaroon
                              .withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                ArangamColors.templeGold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              micMuted
                                  ? Icons.mic_off_rounded
                                  : Icons.graphic_eq_rounded,
                              size: compact ? 13 : 15,
                              color: micMuted
                                  ? ArangamColors.danger
                                  : (isSpeaking
                                      ? ArangamColors.goldBright
                                      : ArangamColors.cream),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                isLocal ? '$name (${s.youLabel})' : name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ArangamColors.cream,
                                  fontSize: compact ? 11 : 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarBackdrop extends StatelessWidget {
  final String name;
  final bool compact;

  const _AvatarBackdrop({required this.name, required this.compact});

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF43131E),
            Color(0xFF240B10),
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: compact ? 44 : 74,
          height: compact ? 44 : 74,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ArangamColors.deepMaroon,
            border: Border.all(
              color: ArangamColors.templeGold.withValues(alpha: 0.65),
              width: 1.8,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: TextStyle(
              color: ArangamColors.cream,
              fontSize: compact ? 16 : 26,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _BadgeChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: label.isEmpty ? 6 : 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
