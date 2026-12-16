import 'package:flutter/material.dart';
import '../l10n/arangam_strings.dart';
import '../services/meeting_controller.dart';
import '../theme/arangam_theme.dart';
import '../utils/platform_permissions.dart';
import 'frosted_glass_panel.dart';

/// Floating frosted-glass control dock that slides & fades away after inactivity.
class FloatingControlBar extends StatelessWidget {
  final MeetingController controller;
  final bool visible;
  final bool chatOpen;
  final bool participantsOpen;
  final bool reactionsOpen;
  final VoidCallback onToggleChat;
  final VoidCallback onToggleParticipants;
  final VoidCallback onToggleReactions;
  final VoidCallback onLeave;
  final VoidCallback onInteraction;

  const FloatingControlBar({
    super.key,
    required this.controller,
    required this.visible,
    required this.chatOpen,
    required this.participantsOpen,
    required this.reactionsOpen,
    required this.onToggleChat,
    required this.onToggleParticipants,
    required this.onToggleReactions,
    required this.onLeave,
    required this.onInteraction,
  });

  static const List<String> _emojis = ['🙏', '👏', '❤️', '🔥', '🎉', '👍'];

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final canPublish = controller.canLocalPublish;
    final raisedCount = controller.raisedHandParticipants.length;

    return AnimatedSlide(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      offset: visible ? Offset.zero : const Offset(0, 1.35),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        opacity: visible ? 1.0 : 0.0,
        child: IgnorePointer(
          ignoring: !visible,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Floating emoji reaction picker bar
              if (reactionsOpen)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FrostedGlassPanel(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    borderRadius: BorderRadius.circular(28),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: _emojis.map((emoji) {
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            onInteraction();
                            controller.sendReaction(emoji);
                            onToggleReactions();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

              // Main control dock
              FrostedGlassPanel(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                borderRadius: BorderRadius.circular(30),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canPublish) ...[
                        _DockButton(
                          icon: controller.micEnabled
                              ? Icons.mic_rounded
                              : Icons.mic_off_rounded,
                          tooltip:
                              controller.micEnabled ? s.mute : s.unmute,
                          active: controller.micEnabled,
                          dangerWhenInactive: true,
                          onTap: () {
                            onInteraction();
                            controller.toggleMic();
                          },
                        ),
                        const SizedBox(width: 8),
                        _DockButton(
                          icon: controller.cameraEnabled
                              ? Icons.videocam_rounded
                              : Icons.videocam_off_rounded,
                          tooltip: controller.cameraEnabled
                              ? s.stopVideo
                              : s.startVideo,
                          active: controller.cameraEnabled,
                          dangerWhenInactive: true,
                          onTap: () {
                            onInteraction();
                            controller.toggleCamera();
                          },
                        ),
                        const SizedBox(width: 8),
                        if (controller.cameraEnabled) ...[
                          _DockButton(
                            icon: Icons.cameraswitch_rounded,
                            tooltip: s.switchCamera,
                            active: false,
                            onTap: () {
                              onInteraction();
                              controller.switchCamera();
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (PlatformPermissions.supportsScreenShare) ...[
                          _DockButton(
                            icon: controller.screenShareEnabled
                                ? Icons.stop_screen_share_rounded
                                : Icons.screen_share_rounded,
                            tooltip: controller.screenShareEnabled
                                ? s.stopShare
                                : s.shareScreen,
                            active: controller.screenShareEnabled,
                            onTap: () {
                              onInteraction();
                              controller.toggleScreenShare();
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],

                      // Raise hand (especially for audience requesting the stage)
                      if (!controller.isHost) ...[
                        _DockButton(
                          icon: Icons.front_hand_rounded,
                          tooltip: controller.localHandRaised
                              ? s.lowerHand
                              : s.raiseHand,
                          active: controller.localHandRaised,
                          onTap: () {
                            onInteraction();
                            controller.toggleRaiseHand();
                          },
                        ),
                        const SizedBox(width: 8),
                      ],

                      // Reactions
                      _DockButton(
                        icon: Icons.emoji_emotions_rounded,
                        tooltip: s.reactions,
                        active: reactionsOpen,
                        onTap: () {
                          onInteraction();
                          onToggleReactions();
                        },
                      ),
                      const SizedBox(width: 8),

                      // Low-bandwidth toggle
                      _DockButton(
                        icon: controller.lowBandwidthMode
                            ? Icons.signal_cellular_alt_1_bar_rounded
                            : Icons.network_check_rounded,
                        tooltip: s.lowBandwidthMode,
                        active: controller.lowBandwidthMode,
                        onTap: () {
                          onInteraction();
                          controller.toggleLowBandwidthMode();
                        },
                      ),
                      const SizedBox(width: 8),

                      // Chat with unread badge
                      _DockButton(
                        icon: Icons.chat_bubble_rounded,
                        tooltip: s.chat,
                        active: chatOpen,
                        badgeCount: controller.unreadChatCount,
                        onTap: () {
                          onInteraction();
                          onToggleChat();
                        },
                      ),
                      const SizedBox(width: 8),

                      // Participants / Host controls with raised-hand badge
                      _DockButton(
                        icon: Icons.people_alt_rounded,
                        tooltip: s.participants,
                        active: participantsOpen,
                        badgeCount: controller.isHost ? raisedCount : 0,
                        onTap: () {
                          onInteraction();
                          onToggleParticipants();
                        },
                      ),
                      const SizedBox(width: 12),

                      // Leave button
                      Tooltip(
                        message: s.leave,
                        child: Material(
                          color: ArangamColors.danger,
                          borderRadius: BorderRadius.circular(22),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: onLeave,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                              child: Icon(
                                Icons.call_end_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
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
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final bool dangerWhenInactive;
  final int badgeCount;
  final VoidCallback onTap;

  const _DockButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    this.dangerWhenInactive = false,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg;
    final Color fg;

    if (active) {
      bg = ArangamColors.templeGold;
      fg = ArangamColors.obsidianMaroon;
    } else if (dangerWhenInactive) {
      bg = ArangamColors.danger.withValues(alpha: 0.24);
      fg = ArangamColors.danger;
    } else {
      bg = isDark
          ? Colors.white.withValues(alpha: 0.10)
          : ArangamColors.deepMaroon.withValues(alpha: 0.10);
      fg = isDark ? ArangamColors.cream : ArangamColors.deepMaroon;
    }

    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Icon(icon, color: fg, size: 21),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: ArangamColors.goldBright,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ArangamColors.obsidianMaroon,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: const TextStyle(
                    color: ArangamColors.obsidianMaroon,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
