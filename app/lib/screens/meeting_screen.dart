import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../l10n/arangam_strings.dart';
import '../models/room_type.dart';
import '../services/meeting_controller.dart';
import '../services/token_service.dart';
import '../state/app_settings.dart';
import '../theme/arangam_theme.dart';
import '../widgets/chat_panel.dart';
import '../widgets/curtain_overlay.dart';
import '../widgets/floating_control_bar.dart';
import '../widgets/floating_reactions.dart';
import '../widgets/frosted_glass_panel.dart';
import '../widgets/kolam_border.dart';
import '../widgets/participants_panel.dart';
import '../widgets/stage_layout.dart';

class MeetingScreen extends StatefulWidget {
  final String roomCode;
  final String displayName;
  final bool isHost;
  final RoomType roomType;
  final bool enableCamera;
  final bool enableMic;
  final bool lowBandwidth;
  final MediaDevice? videoDevice;
  final MediaDevice? audioInputDevice;
  final MediaDevice? audioOutputDevice;

  const MeetingScreen({
    super.key,
    required this.roomCode,
    required this.displayName,
    required this.isHost,
    required this.roomType,
    this.enableCamera = true,
    this.enableMic = true,
    this.lowBandwidth = false,
    this.videoDevice,
    this.audioInputDevice,
    this.audioOutputDevice,
  });

  @override
  State<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends State<MeetingScreen>
    with SingleTickerProviderStateMixin {
  late final MeetingController _controller;
  late final AnimationController _curtainAnim;

  bool _controlsVisible = true;
  bool _chatOpen = false;
  bool _participantsOpen = false;
  bool _reactionsOpen = false;
  bool _leaving = false;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettings>();

    _controller = MeetingController(
      tokenService: TokenService(settings.tokenServerUrl),
      roomCode: widget.roomCode,
      displayName: widget.displayName,
      initialRoomType: widget.roomType,
      isHost: widget.isHost,
      initialLowBandwidth: widget.lowBandwidth,
    );

    // 0.0 = curtains closed, 1.0 = curtains parted open
    _curtainAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
      value: 0.0,
    );

    _connectAndOpenCurtains();
    _resetControlsTimer();
  }

  Future<void> _connectAndOpenCurtains() async {
    await _controller.connect(
      enableCamera: widget.enableCamera,
      enableMic: widget.enableMic,
      videoDevice: widget.videoDevice,
      audioInputDevice: widget.audioInputDevice,
      audioOutputDevice: widget.audioOutputDevice,
    );
    if (mounted) {
      _curtainAnim.forward();
    }
  }

  void _resetControlsTimer() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    if (_chatOpen || _participantsOpen || _reactionsOpen) return;
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_chatOpen && !_participantsOpen && !_reactionsOpen) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  Future<void> _leaveWithCurtain() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    await _curtainAnim.reverse();
    await _controller.leaveRoom();
    if (mounted) {
      context.go('/');
    }
  }

  void _copyRoomLink() {
    final s = ArangamStrings.of(context);
    final url = kIsWeb
        ? '${Uri.base.origin}/room/${widget.roomCode}'
        : '${AppConfig.defaultWebAppUrl}/room/${widget.roomCode}';
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.linkCopied)),
    );
  }

  void _showHostQuickActions(Participant target) {
    if (!_controller.isHost) return;
    final s = ArangamStrings.of(context);
    final isLocal = target == _controller.room?.localParticipant;
    final onStage = _controller.isParticipantOnStage(target);
    final isSpotlight = _controller.spotlightIdentity == target.identity;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(
                isSpotlight ? s.clearSpotlight : s.spotlightParticipant,
              ),
              onTap: () {
                Navigator.pop(ctx);
                _controller.hostToggleSpotlight(target);
              },
            ),
            if (!isLocal && onStage)
              ListTile(
                leading: const Icon(Icons.mic_off_rounded),
                title: Text(s.muteParticipant),
                onTap: () {
                  Navigator.pop(ctx);
                  _controller.hostMuteParticipant(target);
                },
              ),
            if (!isLocal)
              ListTile(
                leading: Icon(
                  onStage ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                ),
                title: Text(onStage ? s.removeFromStage : s.approveToStage),
                onTap: () {
                  Navigator.pop(ctx);
                  _controller.hostSetStageStatus(target, onStage: !onStage);
                },
              ),
            if (!isLocal)
              ListTile(
                leading: const Icon(
                  Icons.person_remove_rounded,
                  color: ArangamColors.danger,
                ),
                title: Text(
                  s.removeParticipant,
                  style: const TextStyle(color: ArangamColors.danger),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _controller.hostRemoveParticipant(target);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _curtainAnim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final settings = context.watch<AppSettings>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChangeNotifierProvider<MeetingController>.value(
      value: _controller,
      child: Consumer<MeetingController>(
        builder: (context, ctrl, _) {
          return Scaffold(
            body: MouseRegion(
              onHover: (_) => _resetControlsTimer(),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _resetControlsTimer,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.8),
                      radius: 1.4,
                      colors: isDark
                          ? const [
                              Color(0xFF42121D),
                              ArangamColors.maroonSurface,
                              ArangamColors.obsidianMaroon,
                            ]
                          : const [
                              Color(0xFFFDF8F0),
                              ArangamColors.cream,
                              Color(0xFFEBD7B7),
                            ],
                    ),
                  ),
                  child: KolamBorderOverlay(
                    opacity: 0.14,
                    child: SafeArea(
                      child: Stack(
                        children: [
                          // Main stage & curved audience content
                          Column(
                            children: [
                              _buildTopBar(context, ctrl, settings, s),
                              if (ctrl.reconnecting)
                                _StatusBanner(
                                  text: s.reconnecting,
                                  color: ArangamColors.templeGold,
                                ),
                              if (!ctrl.canPlaybackAudio)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: ActionChip(
                                    avatar: const Icon(
                                      Icons.volume_up_rounded,
                                      size: 18,
                                    ),
                                    label: Text(s.tapToEnableAudio),
                                    onPressed: ctrl.unlockSafariAudio,
                                  ),
                                ),
                              if (ctrl.bannerMessage != null)
                                _StatusBanner(
                                  text: ctrl.bannerMessage == 'stage_approved'
                                      ? s.hostApprovedStage
                                      : s.hostMovedAudience,
                                  color: ArangamColors.success,
                                  onDismiss: ctrl.clearBanner,
                                ),
                              Expanded(
                                child: ctrl.errorMessage != null &&
                                        ctrl.room == null
                                    ? _ErrorState(
                                        message: ctrl.errorMessage!,
                                        fallbackText: s.connectionFailed,
                                        onBack: () => context.go('/'),
                                      )
                                    : ArangamStageLayout(
                                        controller: ctrl,
                                        onParticipantLongPress:
                                            ctrl.isHost
                                                ? _showHostQuickActions
                                                : null,
                                      ),
                              ),
                              const SizedBox(height: 82),
                            ],
                          ),

                          // Floating emoji reactions
                          Positioned.fill(
                            child: FloatingReactionsOverlay(
                              reactions: ctrl.reactions,
                            ),
                          ),

                          // Side frosted-glass Chat or Participants drawer
                          if (_chatOpen || _participantsOpen)
                            Positioned(
                              top: 66,
                              right: 16,
                              bottom: 94,
                              width: MediaQuery.of(context).size.width > 520
                                  ? 340
                                  : MediaQuery.of(context).size.width - 32,
                              child: _chatOpen
                                  ? ChatPanel(
                                      controller: ctrl,
                                      onClose: () {
                                        setState(() => _chatOpen = false);
                                        ctrl.setChatVisible(false);
                                        _resetControlsTimer();
                                      },
                                    )
                                  : ParticipantsPanel(
                                      controller: ctrl,
                                      onClose: () {
                                        setState(
                                          () => _participantsOpen = false,
                                        );
                                        _resetControlsTimer();
                                      },
                                    ),
                            ),

                          // Auto-hiding Floating Control Bar
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 14,
                            child: Center(
                              child: FloatingControlBar(
                                controller: ctrl,
                                visible: _controlsVisible,
                                chatOpen: _chatOpen,
                                participantsOpen: _participantsOpen,
                                reactionsOpen: _reactionsOpen,
                                onInteraction: _resetControlsTimer,
                                onToggleReactions: () {
                                  setState(
                                    () => _reactionsOpen = !_reactionsOpen,
                                  );
                                },
                                onToggleChat: () {
                                  setState(() {
                                    _chatOpen = !_chatOpen;
                                    if (_chatOpen) _participantsOpen = false;
                                  });
                                  ctrl.setChatVisible(_chatOpen);
                                },
                                onToggleParticipants: () {
                                  setState(() {
                                    _participantsOpen = !_participantsOpen;
                                    if (_participantsOpen) {
                                      _chatOpen = false;
                                      ctrl.setChatVisible(false);
                                    }
                                  });
                                },
                                onLeave: _leaveWithCurtain,
                              ),
                            ),
                          ),

                          // Velvet curtain open/close transition overlay
                          Positioned.fill(
                            child: ArangamCurtainOverlay(
                              progress: _curtainAnim,
                              caption: _leaving
                                  ? s.curtainClosing
                                  : s.curtainOpening,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    MeetingController ctrl,
    AppSettings settings,
    ArangamStrings s,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          FrostedGlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: _copyRoomLink,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ctrl.roomType.icon,
                    size: 16,
                    color: ArangamColors.templeGold,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.roomCode,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: ArangamColors.templeGold,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (ctrl.lowBandwidthMode)
            FrostedGlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              borderRadius: BorderRadius.circular(18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    size: 14,
                    color: ArangamColors.goldBright,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    s.lowBandwidthMode,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const Spacer(),
          FrostedGlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            borderRadius: BorderRadius.circular(20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: settings.toggleLanguage,
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  ),
                  child: Text(
                    settings.locale.languageCode == 'en' ? 'தமிழ்' : 'EN',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: settings.toggleTheme,
                  icon: Icon(
                    settings.isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback? onDismiss;

  const _StatusBanner({
    required this.text,
    required this.color,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: onDismiss,
              child: const Icon(Icons.close_rounded, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final String fallbackText;
  final VoidCallback onBack;

  const _ErrorState({
    required this.message,
    required this.fallbackText,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FrostedGlassPanel(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 42,
                  color: ArangamColors.danger,
                ),
                const SizedBox(height: 12),
                Text(
                  fallbackText,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: onBack,
                  child: const Text('Back to Arangam'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
