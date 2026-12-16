class ChatMessage {
  final String id;
  final String senderIdentity;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final bool isLocal;

  const ChatMessage({
    required this.id,
    required this.senderIdentity,
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.isLocal,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderIdentity': senderIdentity,
        'senderName': senderName,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    required bool isLocal,
  }) {
    return ChatMessage(
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      senderIdentity: (json['senderIdentity'] as String?) ?? '',
      senderName: (json['senderName'] as String?) ?? 'Guest',
      text: (json['text'] as String?) ?? '',
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      isLocal: isLocal,
    );
  }
}
