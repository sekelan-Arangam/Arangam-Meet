import 'dart:convert';
import 'room_type.dart';

/// Structured metadata stored on each LiveKit Participant.
class ParticipantMeta {
  final String role; // 'host' | 'speaker' | 'audience'
  final bool onStage;
  final bool handRaised;
  final RoomType roomType;

  const ParticipantMeta({
    this.role = 'speaker',
    this.onStage = true,
    this.handRaised = false,
    this.roomType = RoomType.casual,
  });

  bool get isHost => role == 'host';

  ParticipantMeta copyWith({
    String? role,
    bool? onStage,
    bool? handRaised,
    RoomType? roomType,
  }) {
    return ParticipantMeta(
      role: role ?? this.role,
      onStage: onStage ?? this.onStage,
      handRaised: handRaised ?? this.handRaised,
      roomType: roomType ?? this.roomType,
    );
  }

  static ParticipantMeta parse(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const ParticipantMeta();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ParticipantMeta(
          role: (decoded['role'] as String?) ?? 'speaker',
          onStage: decoded['onStage'] is bool ? decoded['onStage'] as bool : true,
          handRaised:
              decoded['handRaised'] is bool ? decoded['handRaised'] as bool : false,
          roomType: RoomType.fromId(decoded['roomType'] as String?),
        );
      }
    } catch (_) {
      // Ignore malformed metadata
    }
    return const ParticipantMeta();
  }
}
