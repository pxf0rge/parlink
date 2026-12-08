/// «فضای نمایندگان» — تجربه‌های مشترک بین خود نمایندگان + موضوعات پرتکرار.
library;

/// وضعیت یک موضوع پرتکرار.
enum HotTopicStatus {
  open,
  inReview,
  escalated;

  String get label => switch (this) {
        HotTopicStatus.open => 'در جریان',
        HotTopicStatus.inReview => 'در حال بررسی',
        HotTopicStatus.escalated => 'ارتقا به کمیسیون',
      };
}

/// تجربه‌ای که یک نماینده در فضای مشترک همکاران منتشر می‌کند (مثلاً موضوع انرژی).
class RepExperience {
  const RepExperience({
    required this.id,
    required this.authorName,
    required this.topic,
    required this.title,
    required this.body,
    required this.timeAgo,
    this.likes = 0,
    this.likedByMe = false,
    this.periodLabel = '',
    this.isVeteran = false,
  });

  final String id;
  final String authorName;

  /// موضوع تجربه — مثلاً «انرژی» یا «تعهدات ارزی».
  final String topic;
  final String title;
  final String body;
  final String timeAgo;
  final int likes;
  final bool likedByMe;

  /// برچسب دوره خدمت — مثلاً «دوره یازدهم و دوازدهم».
  final String periodLabel;

  /// نماینده باتجربه / اسبق — برای برجسته‌سازی انتقال تجربه.
  final bool isVeteran;

  RepExperience copyWith({int? likes, bool? likedByMe}) {
    return RepExperience(
      id: id,
      authorName: authorName,
      topic: topic,
      title: title,
      body: body,
      timeAgo: timeAgo,
      likes: likes ?? this.likes,
      likedByMe: likedByMe ?? this.likedByMe,
      periodLabel: periodLabel,
      isVeteran: isVeteran,
    );
  }
}

/// موضوع پرتکرار — چالشی که مردم زیاد با آن به دفاتر مراجعه می‌کنند و
/// نمایندگان باید برای آن فکری کنند.
class HotTopic {
  const HotTopic({
    required this.id,
    required this.title,
    required this.description,
    required this.domainLabel,
    required this.inquiryCount,
    required this.confirmCount,
    required this.status,
    required this.raisedByName,
    required this.raisedAtLabel,
    this.confirmedByMe = false,
  });

  final String id;
  final String title;
  final String description;
  final String domainLabel;

  /// تخمین مراجعات مردمی — مثلاً «۱۴۸ مراجعه».
  final int inquiryCount;
  final int confirmCount;
  final HotTopicStatus status;
  final String raisedByName;
  final String raisedAtLabel;
  final bool confirmedByMe;

  HotTopic copyWith({
    int? confirmCount,
    bool? confirmedByMe,
    HotTopicStatus? status,
  }) {
    return HotTopic(
      id: id,
      title: title,
      description: description,
      domainLabel: domainLabel,
      inquiryCount: inquiryCount,
      confirmCount: confirmCount ?? this.confirmCount,
      status: status ?? this.status,
      raisedByName: raisedByName,
      raisedAtLabel: raisedAtLabel,
      confirmedByMe: confirmedByMe ?? this.confirmedByMe,
    );
  }
}
