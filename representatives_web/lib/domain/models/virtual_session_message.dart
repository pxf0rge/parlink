/// پیام چت متنی در جلسه مجازی (وب نماینده).
class VirtualSessionMessage {
  const VirtualSessionMessage({
    required this.id,
    required this.userId,
    required this.authorName,
    this.authorAvatar,
    required this.authorRole,
    required this.body,
    required this.createdAt,
  });

  final int id;
  final int userId;
  final String authorName;
  final String? authorAvatar;
  final String authorRole;
  final String body;
  final String createdAt;

  bool get isRep => authorRole == 'representative' || authorRole == 'office_chief';

  factory VirtualSessionMessage.fromJson(Map<String, dynamic> j) {
    return VirtualSessionMessage(
      id: (j['id'] as num?)?.toInt() ?? 0,
      userId: (j['userId'] as num?)?.toInt() ?? 0,
      authorName: (j['authorName'] ?? 'کاربر').toString(),
      authorAvatar: j['authorAvatar']?.toString(),
      authorRole: (j['authorRole'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      createdAt: (j['createdAt'] ?? '').toString(),
    );
  }
}
