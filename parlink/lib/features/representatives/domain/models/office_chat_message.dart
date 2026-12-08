class OfficeChatMessage {
  const OfficeChatMessage({
    required this.id,
    required this.body,
    required this.fromMe,
    required this.senderName,
    this.createdAt,
    this.isSeen = false,
    this.seenAt,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentMime,
    this.attachmentSize,
  });

  final String id;
  final String body;
  final bool fromMe;
  final String senderName;
  final DateTime? createdAt;
  final bool isSeen;
  final DateTime? seenAt;
  final String? attachmentUrl;
  final String? attachmentName;
  final String? attachmentMime;
  final int? attachmentSize;

  bool get hasAttachment =>
      attachmentUrl != null && attachmentUrl!.trim().isNotEmpty;

  bool get isImageAttachment {
    final mime = (attachmentMime ?? '').toLowerCase();
    if (mime.startsWith('image/')) return true;
    final target = (attachmentUrl ?? attachmentName ?? '').toLowerCase();
    return target.endsWith('.jpg') ||
        target.endsWith('.jpeg') ||
        target.endsWith('.png') ||
        target.endsWith('.webp') ||
        target.endsWith('.gif');
  }
}
