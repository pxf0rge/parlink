/// «درخواست ارتباط با نماینده» — مدل‌های سمت شهروند.
library;

enum ContactRequestSubject {
  meeting,
  issue,
  consultation,
  report,
  other;

  String get label => switch (this) {
        ContactRequestSubject.meeting => 'درخواست ملاقات',
        ContactRequestSubject.issue => 'پیگیری یک مسئله',
        ContactRequestSubject.consultation => 'درخواست مشاوره',
        ContactRequestSubject.report => 'ارائه گزارش',
        ContactRequestSubject.other => 'سایر',
      };
}

enum ContactPriority {
  normal,
  important,
  urgent;

  String get label => switch (this) {
        ContactPriority.normal => 'عادی',
        ContactPriority.important => 'مهم',
        ContactPriority.urgent => 'فوری',
      };
}

enum ContactRequestStatus {
  pendingReview,
  underReview,
  accepted,
  needsInfo,
  rejected,
  done;

  String get label => switch (this) {
        ContactRequestStatus.pendingReview => 'در انتظار بررسی',
        ContactRequestStatus.underReview => 'در حال بررسی',
        ContactRequestStatus.accepted => 'پذیرفته شده',
        ContactRequestStatus.needsInfo => 'نیازمند اطلاعات بیشتر',
        ContactRequestStatus.rejected => 'رد شده',
        ContactRequestStatus.done => 'انجام شده',
      };
}

class ContactTimelineEvent {
  const ContactTimelineEvent({
    required this.title,
    required this.dateLabel,
  });

  final String title;
  final String dateLabel;
}

class ContactAttachment {
  const ContactAttachment({
    required this.name,
    this.url,
    this.mime,
    this.size,
  });

  final String name;
  final String? url;
  final String? mime;
  final int? size;

  bool get hasUrl => url != null && url!.trim().isNotEmpty;

  factory ContactAttachment.fromJson(dynamic raw) {
    if (raw is String) {
      return ContactAttachment(name: raw);
    }
    if (raw is Map) {
      final m = Map<String, dynamic>.from(raw);
      return ContactAttachment(
        name: (m['name'] ?? 'پیوست').toString(),
        url: m['url']?.toString(),
        mime: m['mime']?.toString(),
        size: (m['size'] as num?)?.toInt(),
      );
    }
    return const ContactAttachment(name: 'پیوست');
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (url != null) 'url': url,
        if (mime != null) 'mime': mime,
        if (size != null) 'size': size,
      };
}

class ContactRequest {
  const ContactRequest({
    required this.id,
    required this.trackingNumber,
    required this.representativeName,
    required this.district,
    required this.subject,
    required this.description,
    required this.priority,
    required this.city,
    required this.createdAtLabel,
    required this.status,
    this.attachments = const [],
    this.timeline = const [],
    this.representativeResponse,
    this.representativeId,
  });

  final String id;
  final String trackingNumber;
  final String representativeName;
  final String district;

  /// عنوان موضوع (نمایشی).
  final String subject;
  final String description;
  final ContactPriority priority;
  final String city;
  final String createdAtLabel;
  final ContactRequestStatus status;

  final List<ContactAttachment> attachments;
  final List<ContactTimelineEvent> timeline;
  final String? representativeResponse;
  final int? representativeId;

  ContactRequest copyWith({
    ContactRequestStatus? status,
    List<ContactTimelineEvent>? timeline,
    String? representativeResponse,
  }) {
    return ContactRequest(
      id: id,
      trackingNumber: trackingNumber,
      representativeName: representativeName,
      district: district,
      subject: subject,
      description: description,
      priority: priority,
      city: city,
      createdAtLabel: createdAtLabel,
      status: status ?? this.status,
      attachments: attachments,
      timeline: timeline ?? this.timeline,
      representativeResponse:
          representativeResponse ?? this.representativeResponse,
      representativeId: representativeId,
    );
  }
}
