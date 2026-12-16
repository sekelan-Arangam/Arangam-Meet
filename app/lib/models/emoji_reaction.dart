class EmojiReaction {
  final String id;
  final String emoji;
  final String senderName;
  final double horizontalSlot; // 0.12 .. 0.88
  final DateTime createdAt;

  const EmojiReaction({
    required this.id,
    required this.emoji,
    required this.senderName,
    required this.horizontalSlot,
    required this.createdAt,
  });
}
