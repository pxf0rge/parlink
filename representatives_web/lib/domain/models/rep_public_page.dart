/// «صفحه عمومی نماینده» — شبکه اجتماعی‌طور: پست عام، لایو ذخیره‌شده، دنبال‌کننده.
library;

/// نوع محتوای صفحه عمومی.
enum RepPagePostKind {
  text,
  image,
  video,
  live;

  String get label => switch (this) {
        RepPagePostKind.text => 'یادداشت',
        RepPagePostKind.image => 'تصویر',
        RepPagePostKind.video => 'ویدیو',
        RepPagePostKind.live => 'لایو ذخیره‌شده',
      };
}

/// پست صفحه عمومی — مطالب عام‌تر از فضای همکاران.
class RepPagePost {
  const RepPagePost({
    required this.id,
    required this.kind,
    required this.body,
    required this.dateLabel,
    this.title = '',
    this.topic = '',
    this.mediaLabel = '',
    this.liveDurationMin,
    this.likes = 0,
    this.views = 0,
    this.commentCount = 0,
    this.isPinned = false,
  });

  final String id;
  final RepPagePostKind kind;
  final String title;
  final String body;
  final String dateLabel;
  final String topic;
  final String mediaLabel;
  final int? liveDurationMin;
  final int likes;
  final int views;
  final int commentCount;
  final bool isPinned;

  bool get isLive => kind == RepPagePostKind.live;

  String get liveDurationLabel {
    final minutes = liveDurationMin ?? 0;
    if (minutes <= 0) return '';
    return '$minutes دقیقه';
  }

  RepPagePost copyWith({
    String? title,
    String? body,
    String? topic,
    int? commentCount,
    bool? isPinned,
  }) {
    return RepPagePost(
      id: id,
      kind: kind,
      body: body ?? this.body,
      dateLabel: dateLabel,
      title: title ?? this.title,
      topic: topic ?? this.topic,
      mediaLabel: mediaLabel,
      liveDurationMin: liveDurationMin,
      likes: likes,
      views: views,
      commentCount: commentCount ?? this.commentCount,
      isPinned: isPinned ?? this.isPinned,
    );
  }
}

/// آمار صفحه عمومی (لایه اجتماعی).
class RepPageStats {
  const RepPageStats({
    required this.followerCount,
    required this.postCount,
    required this.savedLiveCount,
    required this.totalLikes,
  });

  final int followerCount;
  final int postCount;
  final int savedLiveCount;
  final int totalLikes;
}
