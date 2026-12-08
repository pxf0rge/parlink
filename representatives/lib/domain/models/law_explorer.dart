/// «بانک قوانین + هوش مصنوعی» — جست‌وجو و سرگذشت قانون‌ها.
library;

/// یک قانون در بانک اطلاعاتی قوانین.
class LawEntry {
  const LawEntry({
    required this.id,
    required this.title,
    required this.subject,
    required this.approvalDateLabel,
    required this.status,
    this.summary = '',
    this.sourceUrl = '',
  });

  final String id;
  final String title;

  /// حوزه موضوعی — مثلاً «واردات خودرو».
  final String subject;
  final String approvalDateLabel;
  final String status;
  final String summary;
  final String sourceUrl;
}

/// یک رویداد در خط زمانی «سرگذشت قانون».
enum LawTimelineKind {
  approval,
  announcement,
  amendment,
  executive,
  note;

  String get label => switch (this) {
        LawTimelineKind.approval => 'تصویب',
        LawTimelineKind.announcement => 'ابلاغ',
        LawTimelineKind.amendment => 'اصلاحیه',
        LawTimelineKind.executive => 'اجرا',
        LawTimelineKind.note => 'نکته',
      };
}

class LawTimelineEvent {
  const LawTimelineEvent({
    required this.dateLabel,
    required this.title,
    required this.description,
    required this.kind,
  });

  final String dateLabel;
  final String title;
  final String description;
  final LawTimelineKind kind;
}

/// یک قانون ارجاع‌داده‌شده در پاسخ چت‌بات قوانین.
class LawChatSource {
  const LawChatSource({
    required this.id,
    required this.title,
    required this.subject,
    required this.status,
    required this.approvalDateLabel,
    required this.summary,
    required this.isRewritten,
    this.sourceUrl = '',
  });

  final int id;
  final String title;
  final String subject;
  final String status;
  final String approvalDateLabel;
  final String summary;
  final bool isRewritten;
  final String sourceUrl;

  factory LawChatSource.fromJson(Map<String, dynamic> json) => LawChatSource(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: (json['title'] as String?) ?? '',
        subject: (json['subject'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        approvalDateLabel: (json['approvalDateJalali'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        isRewritten: json['isRewritten'] == true,
        sourceUrl: (json['sourceUrl'] as String?) ?? '',
      );
}

/// یک نوبت گفت‌وگو برای تاریخچهٔ چت.
class LawChatTurn {
  const LawChatTurn({required this.role, required this.content});

  final String role; // 'user' | 'assistant'
  final String content;

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

/// پاسخ چت‌بات قوانین از بک‌اند.
class LawChatResult {
  const LawChatResult({
    required this.answer,
    required this.sources,
    required this.aiAvailable,
  });

  final String answer;
  final List<LawChatSource> sources;
  final bool aiAvailable;

  factory LawChatResult.fromJson(Map<String, dynamic> json) => LawChatResult(
        answer: (json['answer'] as String?) ?? '',
        sources: (json['sources'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(LawChatSource.fromJson)
            .toList(growable: false),
        aiAvailable: json['aiAvailable'] == true,
      );
}

/// نتیجه تحلیل هوش مصنوعی از سرگذشت یک قانون.
class LawHistory {
  const LawHistory({
    required this.lawId,
    required this.summary,
    required this.timeline,
    required this.generatedAtLabel,
  });

  final String lawId;
  final String summary;
  final List<LawTimelineEvent> timeline;
  final String generatedAtLabel;
}
