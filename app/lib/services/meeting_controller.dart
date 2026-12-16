import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart' hide ChatMessage;
import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../models/emoji_reaction.dart';
import '../models/participant_meta.dart';
import '../models/room_type.dart';
import '../utils/platform_permissions.dart';
import 'token_service.dart';

/// Holds live LiveKit room state, stage/audience roles, chat, reactions, and media controls.
class MeetingController extends ChangeNotifier {
  static const _topicChat = 'arangam_chat';
  static const _topicReaction = 'arangam_reaction';
  static const _topicSignal = 'arangam_signal';

  final TokenService tokenService;
  final String roomCode;
  final String displayName;
  final bool isHost;
  final String identity;

  Room? _room;
  EventsListener<RoomEvent>? _listener;
  String? _jwt;

  RoomType _roomType;
  bool _connecting = true;
  bool _reconnecting = false;
  bool _disconnected = false;
  String? _errorMessage;
  String? _bannerMessage;

  bool _micEnabled = false;
  bool _cameraEnabled = false;
  bool _screenShareEnabled = false;
  bool _lowBandwidthMode = false;
  bool _localHandRaised = false;
  bool _canPlaybackAudio = true;
  CameraPosition _cameraPosition = CameraPosition.front;
  int _selectedCameraIndex = 0;

  String? _spotlightIdentity;
  final Set<String> _activeSpeakerIds = <String>{};
  final Set<String> _raisedHandIds = <String>{};
  final Map<String, bool> _stageOverrides = <String, bool>{};

  final List<ChatMessage> _messages = <ChatMessage>[];
  int _unreadChatCount = 0;
  bool _chatVisible = false;

  final List<EmojiReaction> _reactions = <EmojiReaction>[];
  final Random _rng = Random();

  MeetingController({
    required this.tokenService,
    required this.roomCode,
    required this.displayName,
    required RoomType initialRoomType,
    required this.isHost,
    bool initialLowBandwidth = false,
  })  : _roomType = initialRoomType,
        _lowBandwidthMode = initialLowBandwidth,
        identity = 'arangam-${const Uuid().v4().substring(0, 8)}';

  // Getters
  Room? get room => _room;
  RoomType get roomType => _roomType;
  bool get connecting => _connecting;
  bool get reconnecting => _reconnecting;
  bool get disconnected => _disconnected;
  String? get errorMessage => _errorMessage;
  String? get bannerMessage => _bannerMessage;

  bool get micEnabled => _micEnabled;
  bool get cameraEnabled => _cameraEnabled;
  bool get screenShareEnabled => _screenShareEnabled;
  bool get lowBandwidthMode => _lowBandwidthMode;
  bool get localHandRaised => _localHandRaised;
  bool get canPlaybackAudio => _canPlaybackAudio;

  String? get spotlightIdentity => _spotlightIdentity;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  int get unreadChatCount => _unreadChatCount;
  List<EmojiReaction> get reactions => List.unmodifiable(_reactions);

  List<Participant> get allParticipants {
    final r = _room;
    if (r == null) return const [];
    final list = <Participant>[];
    if (r.localParticipant != null) {
      list.add(r.localParticipant!);
    }
    list.addAll(r.remoteParticipants.values);
    return list;
  }

  bool isParticipantSpeaking(Participant p) {
    return p.isSpeaking || _activeSpeakerIds.contains(p.identity);
  }

  bool isParticipantHost(Participant p) {
    if (p == _room?.localParticipant) return isHost;
    return ParticipantMeta.parse(p.metadata).isHost;
  }

  bool isParticipantHandRaised(Participant p) {
    if (p == _room?.localParticipant) return _localHandRaised;
    if (_raisedHandIds.contains(p.identity)) return true;
    return ParticipantMeta.parse(p.metadata).handRaised;
  }

  bool isParticipantOnStage(Participant p) {
    if (_stageOverrides.containsKey(p.identity)) {
      return _stageOverrides[p.identity]!;
    }
    if (p == _room?.localParticipant && isHost) return true;
    final meta = ParticipantMeta.parse(p.metadata);
    if (meta.isHost) return true;
    if (p.metadata != null && p.metadata!.isNotEmpty) {
      return meta.onStage;
    }
    return !_roomType.guestsStartInAudience;
  }

  bool get localIsOnStage {
    final local = _room?.localParticipant;
    if (local == null) return isHost || !_roomType.guestsStartInAudience;
    return isParticipantOnStage(local);
  }

  bool get canLocalPublish {
    final local = _room?.localParticipant;
    if (local == null) return false;
    final perm = local.permissions;
    return perm.canPublish && localIsOnStage;
  }

  List<Participant> get stageParticipants {
    final stage = allParticipants.where(isParticipantOnStage).toList();
    // Keep spotlighted speaker first, then screen sharers, then hosts, then active speakers
    stage.sort((a, b) {
      if (a.identity == _spotlightIdentity) return -1;
      if (b.identity == _spotlightIdentity) return 1;
      final aScreen = a.isScreenShareEnabled();
      final bScreen = b.isScreenShareEnabled();
      if (aScreen != bScreen) return aScreen ? -1 : 1;
      final aHost = isParticipantHost(a);
      final bHost = isParticipantHost(b);
      if (aHost != bHost) return aHost ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return stage;
  }

  List<Participant> get audienceParticipants {
    final audience = allParticipants.where((p) => !isParticipantOnStage(p)).toList();
    // Raised hands appear first in the audience row
    audience.sort((a, b) {
      final aHand = isParticipantHandRaised(a);
      final bHand = isParticipantHandRaised(b);
      if (aHand != bHand) return aHand ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return audience;
  }

  List<Participant> get raisedHandParticipants {
    return allParticipants
        .where((p) => !isParticipantOnStage(p) && isParticipantHandRaised(p))
        .toList();
  }

  void setChatVisible(bool visible) {
    _chatVisible = visible;
    if (visible) {
      _unreadChatCount = 0;
    }
    notifyListeners();
  }

  void clearBanner() {
    _bannerMessage = null;
    notifyListeners();
  }

  /// Connects to LiveKit using a token minted by the Arangam token server.
  Future<void> connect({
    required bool enableCamera,
    required bool enableMic,
    MediaDevice? videoDevice,
    MediaDevice? audioInputDevice,
    MediaDevice? audioOutputDevice,
  }) async {
    _connecting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await PlatformPermissions.requestMediaPermissions(
        camera: enableCamera,
        microphone: enableMic,
      );

      final tokenRes = await tokenService.fetchToken(
        roomCode: roomCode,
        participantName: displayName,
        identity: identity,
        roomType: _roomType,
        isHost: isHost,
      );

      _jwt = tokenRes.token;
      _roomType = tokenRes.roomType;

      final roomOptions = RoomOptions(
        adaptiveStream: true,
        dynacast: true,
        defaultCameraCaptureOptions: CameraCaptureOptions(
          deviceId: videoDevice?.deviceId,
          cameraPosition: _cameraPosition,
          params: _lowBandwidthMode
              ? VideoParametersPresets.h180_169
              : VideoParametersPresets.h720_169,
        ),
        defaultAudioCaptureOptions: AudioCaptureOptions(
          deviceId: audioInputDevice?.deviceId,
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true,
        ),
        defaultVideoPublishOptions: VideoPublishOptions(
          simulcast: true,
          videoEncoding: _lowBandwidthMode
              ? VideoParametersPresets.h180_169.encoding
              : VideoParametersPresets.h720_169.encoding,
        ),
      );

      final room = Room(roomOptions: roomOptions);
      _room = room;
      _attachRoomListeners(room);

      await room.connect(
        tokenRes.url,
        tokenRes.token,
        connectOptions: const ConnectOptions(autoSubscribe: true),
      );

      _parseRoomMetadata(room.metadata);
      _canPlaybackAudio = room.canPlaybackAudio;

      if (audioOutputDevice != null) {
        try {
          await room.setAudioOutputDevice(audioOutputDevice);
        } catch (_) {}
      }

      // Only publish camera/mic if this participant has stage publish permissions
      final canPublishNow =
          (room.localParticipant?.permissions.canPublish ?? false) &&
              tokenRes.onStage;

      if (canPublishNow) {
        if (enableMic) {
          try {
            await room.localParticipant?.setMicrophoneEnabled(true);
            _micEnabled = true;
          } catch (_) {
            _micEnabled = false;
          }
        }
        if (enableCamera && !_lowBandwidthMode) {
          try {
            await room.localParticipant?.setCameraEnabled(true);
            _cameraEnabled = true;
          } catch (_) {
            _cameraEnabled = false;
          }
        }
      }

      if (_lowBandwidthMode) {
        await _applyLowBandwidthToRemoteTracks(true);
      }

      _connecting = false;
      notifyListeners();
    } catch (e) {
      _connecting = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void _attachRoomListeners(Room room) {
    _listener = room.createListener()
      ..on<RoomDisconnectedEvent>((event) {
        _disconnected = true;
        _reconnecting = false;
        notifyListeners();
      })
      ..on<RoomReconnectingEvent>((event) {
        _reconnecting = true;
        notifyListeners();
      })
      ..on<RoomReconnectedEvent>((event) {
        _reconnecting = false;
        notifyListeners();
      })
      ..on<ParticipantConnectedEvent>((event) {
        notifyListeners();
      })
      ..on<ParticipantDisconnectedEvent>((event) {
        _raisedHandIds.remove(event.participant.identity);
        _stageOverrides.remove(event.participant.identity);
        if (_spotlightIdentity == event.participant.identity) {
          _spotlightIdentity = null;
        }
        notifyListeners();
      })
      ..on<TrackPublishedEvent>((_) => notifyListeners())
      ..on<TrackUnpublishedEvent>((_) => notifyListeners())
      ..on<TrackSubscribedEvent>((event) {
        if (_lowBandwidthMode && event.publication.kind == TrackType.VIDEO) {
          _configureRemoteVideoForLowBandwidth(event.publication);
        }
        notifyListeners();
      })
      ..on<TrackUnsubscribedEvent>((_) => notifyListeners())
      ..on<TrackMutedEvent>((event) {
        _syncLocalMediaFlags();
        notifyListeners();
      })
      ..on<TrackUnmutedEvent>((event) {
        _syncLocalMediaFlags();
        notifyListeners();
      })
      ..on<LocalTrackPublishedEvent>((_) {
        _syncLocalMediaFlags();
        notifyListeners();
      })
      ..on<LocalTrackUnpublishedEvent>((_) {
        _syncLocalMediaFlags();
        notifyListeners();
      })
      ..on<ActiveSpeakersChangedEvent>((event) {
        _activeSpeakerIds
          ..clear()
          ..addAll(event.speakers.map((s) => s.identity));
        notifyListeners();
      })
      ..on<ParticipantMetadataUpdatedEvent>((event) {
        final meta = ParticipantMeta.parse(event.participant.metadata);
        _stageOverrides[event.participant.identity] = meta.onStage;
        if (!meta.onStage && event.participant == _room?.localParticipant) {
          _disableLocalTracksOnDemote();
        }
        notifyListeners();
      })
      ..on<RoomMetadataChangedEvent>((event) {
        _parseRoomMetadata(event.metadata);
        notifyListeners();
      })
      ..on<AudioPlaybackStatusChanged>((event) {
        _canPlaybackAudio = room.canPlaybackAudio;
        notifyListeners();
      })
      ..on<DataReceivedEvent>((event) {
        _handleDataEvent(event);
      });
  }

  void _syncLocalMediaFlags() {
    final local = _room?.localParticipant;
    if (local == null) return;
    _micEnabled = local.isMicrophoneEnabled();
    _cameraEnabled = local.isCameraEnabled();
    _screenShareEnabled = local.isScreenShareEnabled();
  }

  void _parseRoomMetadata(String? raw) {
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        if (decoded['roomType'] is String) {
          _roomType = RoomType.fromId(decoded['roomType'] as String);
        }
        if (decoded.containsKey('spotlightIdentity')) {
          _spotlightIdentity = decoded['spotlightIdentity'] as String?;
        }
      }
    } catch (_) {}
  }

  Future<void> _disableLocalTracksOnDemote() async {
    final local = _room?.localParticipant;
    if (local == null) return;
    try {
      await local.setMicrophoneEnabled(false);
      await local.setCameraEnabled(false);
      await local.setScreenShareEnabled(false);
    } catch (_) {}
    _syncLocalMediaFlags();
    notifyListeners();
  }

  void _handleDataEvent(DataReceivedEvent event) {
    final topic = event.topic ?? '';
    Map<String, dynamic>? payload;
    try {
      final decoded = jsonDecode(utf8.decode(event.data));
      if (decoded is Map<String, dynamic>) {
        payload = decoded;
      }
    } catch (_) {
      return;
    }
    if (payload == null) return;

    if (topic == _topicChat) {
      final msg = ChatMessage.fromJson(payload, isLocal: false);
      _messages.add(msg);
      if (!_chatVisible) {
        _unreadChatCount += 1;
      }
      notifyListeners();
      return;
    }

    if (topic == _topicReaction) {
      final emoji = (payload['emoji'] as String?) ?? '👏';
      final sender = (payload['senderName'] as String?) ??
          event.participant?.name ??
          'Guest';
      _spawnReaction(emoji, sender);
      return;
    }

    if (topic == _topicSignal) {
      final type = payload['type'] as String?;
      final target = payload['targetIdentity'] as String?;
      final senderId = event.participant?.identity ?? event.participantIdentity;

      if (type == 'hand_raise') {
        final raised = payload['raised'] == true;
        if (raised) {
          _raisedHandIds.add(senderId);
        } else {
          _raisedHandIds.remove(senderId);
        }
        notifyListeners();
      } else if (type == 'spotlight') {
        _spotlightIdentity = target;
        notifyListeners();
      } else if (type == 'stage_change' && target != null) {
        final onStage = payload['onStage'] == true;
        _stageOverrides[target] = onStage;
        _raisedHandIds.remove(target);
        if (target == identity) {
          _localHandRaised = false;
          _bannerMessage = onStage ? 'stage_approved' : 'stage_removed';
          if (!onStage) {
            _disableLocalTracksOnDemote();
          }
        }
        notifyListeners();
      } else if (type == 'force_mute' && target == identity) {
        _room?.localParticipant?.setMicrophoneEnabled(false);
        _micEnabled = false;
        notifyListeners();
      }
    }
  }

  Future<void> unlockSafariAudio() async {
    final r = _room;
    if (r == null) return;
    try {
      await r.startAudio();
      _canPlaybackAudio = r.canPlaybackAudio;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleMic() async {
    final local = _room?.localParticipant;
    if (local == null || !canLocalPublish) return;
    try {
      final next = !_micEnabled;
      await local.setMicrophoneEnabled(next);
      _micEnabled = next;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleCamera() async {
    final local = _room?.localParticipant;
    if (local == null || !canLocalPublish) return;
    try {
      final next = !_cameraEnabled;
      await local.setCameraEnabled(
        next,
        cameraCaptureOptions: CameraCaptureOptions(
          cameraPosition: _cameraPosition,
          params: _lowBandwidthMode
              ? VideoParametersPresets.h180_169
              : VideoParametersPresets.h720_169,
        ),
      );
      _cameraEnabled = next;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Switches front/back camera on mobile, or cycles video input devices on web/desktop.
  Future<void> switchCamera() async {
    final local = _room?.localParticipant;
    if (local == null || !_cameraEnabled) return;

    try {
      if (PlatformPermissions.isMobileNative) {
        _cameraPosition = _cameraPosition == CameraPosition.front
            ? CameraPosition.back
            : CameraPosition.front;
        final camPubs = local.videoTrackPublications
            .where((p) => p.source == TrackSource.camera)
            .toList();
        final camPub = camPubs.isNotEmpty ? camPubs.first : null;
        final track = camPub?.track;
        if (track is LocalVideoTrack) {
          await track.restartTrack(
            CameraCaptureOptions(
              cameraPosition: _cameraPosition,
              params: _lowBandwidthMode
                  ? VideoParametersPresets.h180_169
                  : VideoParametersPresets.h720_169,
            ),
          );
        }
      } else {
        final devices = await Hardware.instance.enumerateDevices();
        final videoInputs =
            devices.where((d) => d.kind == 'videoinput').toList();
        if (videoInputs.length > 1) {
          _selectedCameraIndex = (_selectedCameraIndex + 1) % videoInputs.length;
          await _room?.setVideoInputDevice(videoInputs[_selectedCameraIndex]);
        }
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Toggles screen share on Web and Windows (gracefully handles user cancellation).
  Future<void> toggleScreenShare() async {
    final local = _room?.localParticipant;
    if (local == null || !canLocalPublish) return;
    if (!PlatformPermissions.supportsScreenShare) return;

    try {
      final next = !_screenShareEnabled;
      await local.setScreenShareEnabled(next);
      _screenShareEnabled = next;
      notifyListeners();
    } catch (_) {
      // User likely cancelled the browser/OS screen picker
      _syncLocalMediaFlags();
      notifyListeners();
    }
  }

  /// Toggles audio-first low-bandwidth mode (reduces local & remote video quality).
  Future<void> toggleLowBandwidthMode() async {
    _lowBandwidthMode = !_lowBandwidthMode;
    if (_lowBandwidthMode && _cameraEnabled) {
      try {
        await _room?.localParticipant?.setCameraEnabled(false);
        _cameraEnabled = false;
      } catch (_) {}
    }
    await _applyLowBandwidthToRemoteTracks(_lowBandwidthMode);
    notifyListeners();
  }

  Future<void> _applyLowBandwidthToRemoteTracks(bool enableLow) async {
    final r = _room;
    if (r == null) return;
    for (final participant in r.remoteParticipants.values) {
      for (final pub in participant.videoTrackPublications) {
        if (enableLow) {
          await _configureRemoteVideoForLowBandwidth(pub);
        } else {
          try {
            await pub.enable();
            await pub.setVideoQuality(VideoQuality.HIGH);
          } catch (_) {}
        }
      }
    }
  }

  Future<void> _configureRemoteVideoForLowBandwidth(
    RemoteTrackPublication pub,
  ) async {
    try {
      if (pub.isScreenShare || pub.participant.identity == _spotlightIdentity) {
        await pub.enable();
        await pub.setVideoQuality(VideoQuality.LOW);
      } else {
        await pub.setVideoQuality(VideoQuality.LOW);
      }
    } catch (_) {}
  }

  Future<void> toggleRaiseHand() async {
    _localHandRaised = !_localHandRaised;
    if (_localHandRaised) {
      _raisedHandIds.add(identity);
    } else {
      _raisedHandIds.remove(identity);
    }
    notifyListeners();

    await _publishData(_topicSignal, {
      'type': 'hand_raise',
      'raised': _localHandRaised,
    });
  }

  Future<void> sendChatMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final msg = ChatMessage(
      id: const Uuid().v4(),
      senderIdentity: identity,
      senderName: displayName,
      text: trimmed,
      timestamp: DateTime.now(),
      isLocal: true,
    );
    _messages.add(msg);
    notifyListeners();

    await _publishData(_topicChat, msg.toJson());
  }

  Future<void> sendReaction(String emoji) async {
    _spawnReaction(emoji, displayName);
    await _publishData(_topicReaction, {
      'emoji': emoji,
      'senderName': displayName,
    });
  }

  void _spawnReaction(String emoji, String senderName) {
    final reaction = EmojiReaction(
      id: const Uuid().v4(),
      emoji: emoji,
      senderName: senderName,
      horizontalSlot: 0.14 + _rng.nextDouble() * 0.72,
      createdAt: DateTime.now(),
    );
    _reactions.add(reaction);
    notifyListeners();

    Timer(const Duration(milliseconds: 3200), () {
      _reactions.removeWhere((r) => r.id == reaction.id);
      notifyListeners();
    });
  }

  // Host moderation controls
  Future<void> hostMuteParticipant(Participant target) async {
    if (!isHost) return;
    await _publishData(_topicSignal, {
      'type': 'force_mute',
      'targetIdentity': target.identity,
    });
    if (_jwt != null) {
      try {
        final audioSid = target.audioTrackPublications.isNotEmpty ? target.audioTrackPublications.first.sid : null;
        await tokenService.performHostAction(
          hostJwt: _jwt!,
          roomCode: roomCode,
          action: 'mute',
          targetIdentity: target.identity,
          trackSid: audioSid,
        );
      } catch (_) {}
    }
  }

  Future<void> hostRemoveParticipant(Participant target) async {
    if (!isHost || _jwt == null) return;
    try {
      await tokenService.performHostAction(
        hostJwt: _jwt!,
        roomCode: roomCode,
        action: 'remove',
        targetIdentity: target.identity,
      );
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> hostSetStageStatus(Participant target, {required bool onStage}) async {
    if (!isHost) return;
    _stageOverrides[target.identity] = onStage;
    _raisedHandIds.remove(target.identity);
    notifyListeners();

    await _publishData(_topicSignal, {
      'type': 'stage_change',
      'targetIdentity': target.identity,
      'onStage': onStage,
    });

    if (_jwt != null) {
      try {
        await tokenService.performHostAction(
          hostJwt: _jwt!,
          roomCode: roomCode,
          action: onStage ? 'promote' : 'demote',
          targetIdentity: target.identity,
        );
      } catch (_) {}
    }
  }

  Future<void> hostToggleSpotlight(Participant target) async {
    if (!isHost) return;
    final nextId =
        _spotlightIdentity == target.identity ? null : target.identity;
    _spotlightIdentity = nextId;
    notifyListeners();

    await _publishData(_topicSignal, {
      'type': 'spotlight',
      'targetIdentity': nextId,
    });

    if (_jwt != null) {
      try {
        await tokenService.performHostAction(
          hostJwt: _jwt!,
          roomCode: roomCode,
          action: 'spotlight',
          targetIdentity: nextId ?? '',
        );
      } catch (_) {}
    }
  }

  Future<void> _publishData(String topic, Map<String, dynamic> payload) async {
    final local = _room?.localParticipant;
    if (local == null) return;
    try {
      await local.publishData(
        utf8.encode(jsonEncode(payload)),
        reliable: true,
        topic: topic,
      );
    } catch (_) {}
  }

  Future<void> leaveRoom() async {
    try {
      await _listener?.dispose();
      _listener = null;
      await _room?.disconnect();
      await _room?.dispose();
      _room = null;
    } catch (_) {}
  }

  @override
  void dispose() {
    _listener?.dispose();
    _room?.dispose();
    super.dispose();
  }
}
