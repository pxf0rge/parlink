/// پیام چت متنی در جلسه مجازی شهروند (وب).
class VirtualSessionChatMessage {
  const VirtualSessionChatMessage({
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

  factory VirtualSessionChatMessage.fromJson(Map<String, dynamic> j) {
    return VirtualSessionChatMessage(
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

/// پرسش مطرح‌شده توسط شهروند در جلسه مجازی (وب).
class VirtualSessionQuestionItem {
  const VirtualSessionQuestionItem({
    required this.id,
    required this.userId,
    required this.authorName,
    this.authorAvatar,
    required this.body,
    this.answerText,
    this.isAnswered = false,
    this.answeredAt,
    this.likeCount = 0,
    this.likedByMe = false,
    required this.createdAt,
  });

  final int id;
  final int userId;
  final String authorName;
  final String? authorAvatar;
  final String body;
  final String? answerText;
  final bool isAnswered;
  final String? answeredAt;
  final int likeCount;
  final bool likedByMe;
  final String createdAt;

  VirtualSessionQuestionItem copyWith({
    String? answerText,
    bool? isAnswered,
    String? answeredAt,
    int? likeCount,
    bool? likedByMe,
  }) {
    return VirtualSessionQuestionItem(
      id: id,
      userId: userId,
      authorName: authorName,
      authorAvatar: authorAvatar,
      body: body,
      answerText: answerText ?? this.answerText,
      isAnswered: isAnswered ?? this.isAnswered,
      answeredAt: answeredAt ?? this.answeredAt,
      likeCount: likeCount ?? this.likeCount,
      likedByMe: likedByMe ?? this.likedByMe,
      createdAt: createdAt,
    );
  }

  factory VirtualSessionQuestionItem.fromJson(Map<String, dynamic> j) {
    return VirtualSessionQuestionItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      userId: (j['userId'] as num?)?.toInt() ?? 0,
      authorName: (j['authorName'] ?? 'شهروند').toString(),
      authorAvatar: j['authorAvatar']?.toString(),
      body: (j['body'] ?? '').toString(),
      answerText: j['answerText']?.toString(),
      isAnswered: j['isAnswered'] == true,
      answeredAt: j['answeredAt']?.toString(),
      likeCount: (j['likeCount'] as num?)?.toInt() ?? 0,
      likedByMe: j['likedByMe'] == true,
      createdAt: (j['createdAt'] ?? '').toString(),
    );
  }
}
