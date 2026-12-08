class OfficeChatMessage {
  const OfficeChatMessage({
    required this.id,
    required this.body,
    required this.fromMe,
    required this.senderName,
    this.createdAt,
    this.isSeen = false,
    this.seenAt,
  });

  final String id;
  final String body;
  final bool fromMe;
  final String senderName;
  final DateTime? createdAt;
  final bool isSeen;
  final DateTime? seenAt;
}
