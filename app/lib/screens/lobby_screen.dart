import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../l10n/arangam_strings.dart';
import '../models/room_type.dart';
import '../state/app_settings.dart';
import '../theme/arangam_theme.dart';
import '../utils/platform_permissions.dart';
import '../widgets/frosted_glass_panel.dart';
import '../widgets/kolam_border.dart';

/// Pre-join Green Room: camera preview, mic/cam toggles, device selection,
/// low-bandwidth toggle, shareable link copy, and graceful permission handling.
class LobbyScreen extends StatefulWidget {
  final String roomCode;
  final bool isHost;
  final RoomType roomType;

  const LobbyScreen({
    super.key,
    required this.roomCode,
    required this.isHost,
    required this.roomType,
  });

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final TextEditingController _nameController = TextEditingController();

  LocalVideoTrack? _previewTrack;
  bool _cameraEnabled = true;
  bool _micEnabled = true;
  bool _lowBandwidth = false;
  bool _loadingDevices = true;
  String? _permissionError;

  List<MediaDevice> _cameras = const [];
  List<MediaDevice> _mics = const [];
  List<MediaDevice> _speakers = const [];
  MediaDevice? _selectedCamera;
  MediaDevice? _selectedMic;
  MediaDevice? _selectedSpeaker;

  @override
  void initState() {
    super.initState();
    final settings = context.read<AppSettings>();
    _nameController.text = settings.displayName;
    if (!widget.isHost && widget.roomType.guestsStartInAudience) {
      _cameraEnabled = false;
      _micEnabled = false;
    }
    _initDevicesAndPreview();
  }

  Future<void> _initDevicesAndPreview() async {
    setState(() {
      _loadingDevices = true;
      _permissionError = null;
    });

    final granted = await PlatformPermissions.requestMediaPermissions(
      camera: _cameraEnabled,
      microphone: _micEnabled,
    );
    if (!granted) {
      if (mounted) {
        setState(() {
          _loadingDevices = false;
          _cameraEnabled = false;
          _micEnabled = false;
          _permissionError = ArangamStrings.of(context).permissionDenied;
        });
      }
      return;
    }

    try {
      final devices = await Hardware.instance.enumerateDevices();
      _cameras = devices.where((d) => d.kind == 'videoinput').toList();
      _mics = devices.where((d) => d.kind == 'audioinput').toList();
      _speakers = devices.where((d) => d.kind == 'audiooutput').toList();

      _selectedCamera ??= _cameras.isNotEmpty ? _cameras.first : null;
      _selectedMic ??= _mics.isNotEmpty ? _mics.first : null;
      _selectedSpeaker ??= _speakers.isNotEmpty ? _speakers.first : null;

      if (_cameraEnabled) {
        await _startCameraPreview();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _permissionError = ArangamStrings.of(context).permissionDenied;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loadingDevices = false);
      }
    }
  }

  Future<void> _startCameraPreview() async {
    await _stopCameraPreview();
    try {
      final track = await LocalVideoTrack.createCameraTrack(
        CameraCaptureOptions(
          deviceId: _selectedCamera?.deviceId,
          params: _lowBandwidth
              ? VideoParametersPresets.h180_169
              : VideoParametersPresets.h540_169,
        ),
      );
      await track.start();
      if (!mounted) {
        await track.stop();
        await track.dispose();
        return;
      }
      setState(() {
        _previewTrack = track;
        _permissionError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _cameraEnabled = false;
          _permissionError = ArangamStrings.of(context).permissionDenied;
        });
      }
    }
  }

  Future<void> _stopCameraPreview() async {
    final track = _previewTrack;
    _previewTrack = null;
    if (track != null) {
      try {
        await track.stop();
        await track.dispose();
      } catch (_) {}
    }
  }

  Future<void> _toggleCamera() async {
    if (_cameraEnabled) {
      await _stopCameraPreview();
      setState(() => _cameraEnabled = false);
    } else {
      setState(() => _cameraEnabled = true);
      await _startCameraPreview();
    }
  }

  String _buildShareLink() {
    if (kIsWeb) {
      final origin = Uri.base.origin;
      return '$origin/room/${widget.roomCode}';
    }
    return '${AppConfig.defaultWebAppUrl}/room/${widget.roomCode}';
  }

  Future<void> _copyLink() async {
    final s = ArangamStrings.of(context);
    await Clipboard.setData(ClipboardData(text: _buildShareLink()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.linkCopied)),
    );
  }

  Future<void> _enterStage() async {
    final s = ArangamStrings.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.enterNameError)),
      );
      return;
    }

    await context.read<AppSettings>().setDisplayName(name);
    await _stopCameraPreview();
    if (!mounted) return;

    context.go(
      '/room/${widget.roomCode}/live',
      extra: {
        'displayName': name,
        'isHost': widget.isHost,
        'roomType': widget.roomType,
        'enableCamera': _cameraEnabled,
        'enableMic': _micEnabled,
        'lowBandwidth': _lowBandwidth,
        'videoDevice': _selectedCamera,
        'audioInputDevice': _selectedMic,
        'audioOutputDevice': _selectedSpeaker,
      },
    );
  }

  @override
  void dispose() {
    _stopCameraPreview();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ArangamStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.7),
            radius: 1.3,
            colors: isDark
                ? const [
                    Color(0xFF4F1622),
                    ArangamColors.maroonSurface,
                    ArangamColors.obsidianMaroon,
                  ]
                : const [
                    Color(0xFFFDF8F0),
                    ArangamColors.cream,
                    Color(0xFFEEDDC2),
                  ],
          ),
        ),
        child: KolamBorderOverlay(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header bar
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.lobbyTitle,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  '${widget.roomCode}  •  ${widget.roomType.label(s)}',
                                  style: const TextStyle(
                                    color: ArangamColors.templeGold,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _copyLink,
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: Text(s.copyLink),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 720;
                          final preview = _buildPreviewPanel(context, s);
                          final controls = _buildSettingsPanel(context, s);
                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: preview),
                                const SizedBox(width: 20),
                                Expanded(flex: 2, child: controls),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              preview,
                              const SizedBox(height: 18),
                              controls,
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewPanel(BuildContext context, ArangamStrings s) {
    return FrostedGlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(28),
              ),
              child: Container(
                color: ArangamColors.obsidianMaroon,
                child: _loadingDevices
                    ? const Center(child: CircularProgressIndicator())
                    : (_previewTrack != null && _cameraEnabled)
                        ? VideoTrackRenderer(
                            _previewTrack!,
                            fit: VideoViewFit.cover,
                          )
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.videocam_off_rounded,
                                  size: 40,
                                  color: ArangamColors.templeGold,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.cameraOff,
                                  style: const TextStyle(
                                    color: ArangamColors.cream,
                                  ),
                                ),
                              ],
                            ),
                          ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _micEnabled
                      ? ArangamColors.templeGold
                      : ArangamColors.danger,
                  foregroundColor:
                      _micEnabled ? ArangamColors.obsidianMaroon : Colors.white,
                ),
                onPressed: () => setState(() => _micEnabled = !_micEnabled),
                icon: Icon(
                  _micEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
                ),
                label: Text(_micEnabled ? s.mute : s.unmute),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _cameraEnabled
                      ? ArangamColors.templeGold
                      : ArangamColors.danger,
                  foregroundColor: _cameraEnabled
                      ? ArangamColors.obsidianMaroon
                      : Colors.white,
                ),
                onPressed: _toggleCamera,
                icon: Icon(
                  _cameraEnabled
                      ? Icons.videocam_rounded
                      : Icons.videocam_off_rounded,
                ),
                label: Text(_cameraEnabled ? s.stopVideo : s.startVideo),
              ),
            ],
          ),
          if (_permissionError != null) ...[
            const SizedBox(height: 12),
            Text(
              _permissionError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ArangamColors.danger,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSettingsPanel(BuildContext context, ArangamStrings s) {
    return FrostedGlassPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: s.displayName,
              prefixIcon: const Icon(Icons.person_rounded),
            ),
          ),
          const SizedBox(height: 14),

          if (_cameras.isNotEmpty) ...[
            _DeviceDropdown(
              label: s.camera,
              icon: Icons.videocam_rounded,
              devices: _cameras,
              selected: _selectedCamera,
              onChanged: (d) async {
                setState(() => _selectedCamera = d);
                if (_cameraEnabled) await _startCameraPreview();
              },
            ),
            const SizedBox(height: 12),
          ],

          if (_mics.isNotEmpty) ...[
            _DeviceDropdown(
              label: s.microphone,
              icon: Icons.mic_rounded,
              devices: _mics,
              selected: _selectedMic,
              onChanged: (d) => setState(() => _selectedMic = d),
            ),
            const SizedBox(height: 12),
          ],

          if (_speakers.isNotEmpty) ...[
            _DeviceDropdown(
              label: s.speaker,
              icon: Icons.volume_up_rounded,
              devices: _speakers,
              selected: _selectedSpeaker,
              onChanged: (d) => setState(() => _selectedSpeaker = d),
            ),
            const SizedBox(height: 12),
          ],

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              s.lowBandwidthMode,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(s.lowBandwidthHint, style: const TextStyle(fontSize: 12)),
            value: _lowBandwidth,
            onChanged: (v) async {
              setState(() => _lowBandwidth = v);
              if (v && _cameraEnabled) {
                await _stopCameraPreview();
                setState(() => _cameraEnabled = false);
              }
            },
          ),

          if (!widget.isHost && widget.roomType.guestsStartInAudience) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ArangamColors.templeGold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                s.audienceJoinNotice,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],

          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _enterStage,
            icon: const Icon(Icons.theater_comedy_rounded),
            label: Text(s.enterStage),
          ),
        ],
      ),
    );
  }
}

class _DeviceDropdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<MediaDevice> devices;
  final MediaDevice? selected;
  final ValueChanged<MediaDevice?> onChanged;

  const _DeviceDropdown({
    required this.label,
    required this.icon,
    required this.devices,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<MediaDevice>(
      value: devices.contains(selected) ? selected : devices.first,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19),
        isDense: true,
      ),
      items: devices.map((d) {
        final title = d.label.isNotEmpty ? d.label : d.deviceId;
        return DropdownMenuItem<MediaDevice>(
          value: d,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}
