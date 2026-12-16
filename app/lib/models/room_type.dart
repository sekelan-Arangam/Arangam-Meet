import 'package:flutter/material.dart';
import '../l10n/arangam_strings.dart';

/// Four room archetypes chosen when creating an Arangam meeting.
/// Each alters initial stage/audience placement and LiveKit publish permissions.
enum RoomType {
  classroom,
  discussion,
  presentation,
  casual;

  String get id => name;

  static RoomType fromId(String? value) {
    switch (value?.toLowerCase()) {
      case 'classroom':
        return RoomType.classroom;
      case 'discussion':
        return RoomType.discussion;
      case 'presentation':
        return RoomType.presentation;
      case 'casual':
      default:
        return RoomType.casual;
    }
  }

  /// Whether non-host guests start as listen-only audience members.
  bool get guestsStartInAudience =>
      this == RoomType.classroom || this == RoomType.presentation;

  IconData get icon {
    switch (this) {
      case RoomType.classroom:
        return Icons.school_rounded;
      case RoomType.discussion:
        return Icons.groups_rounded;
      case RoomType.presentation:
        return Icons.co_present_rounded;
      case RoomType.casual:
        return Icons.spa_rounded;
    }
  }

  String label(ArangamStrings s) {
    switch (this) {
      case RoomType.classroom:
        return s.classroomTitle;
      case RoomType.discussion:
        return s.discussionTitle;
      case RoomType.presentation:
        return s.presentationTitle;
      case RoomType.casual:
        return s.casualTitle;
    }
  }

  String description(ArangamStrings s) {
    switch (this) {
      case RoomType.classroom:
        return s.classroomDesc;
      case RoomType.discussion:
        return s.discussionDesc;
      case RoomType.presentation:
        return s.presentationDesc;
      case RoomType.casual:
        return s.casualDesc;
    }
  }
}
