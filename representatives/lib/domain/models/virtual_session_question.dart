/// پرسش شهروند در جلسه مجازی همراه با لایک‌ها و پاسخ نماینده.
class VirtualSessionQuestion {
  const VirtualSessionQuestion({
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

  VirtualSessionQuestion copyWith({
    String? answerText,
    bool? isAnswered,
    String? answeredAt,
    int? likeCount,
    bool? likedByMe,
  }) {
    return VirtualSessionQuestion(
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

  factory VirtualSessionQuestion.fromJson(Map<String, dynamic> j) {
    return VirtualSessionQuestion(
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
