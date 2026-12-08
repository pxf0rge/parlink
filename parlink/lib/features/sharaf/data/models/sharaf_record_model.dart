class SharafFeedbackItem {
  final int id;
  final String? authorName;
  final String reviewerRole;
  final String decision; // 'approved', 'revision_requested', 'comment'
  final String feedbackText;
  final DateTime createdAt;

  const SharafFeedbackItem({
    required this.id,
    this.authorName,
    required this.reviewerRole,
    required this.decision,
    required this.feedbackText,
    required this.createdAt,
  });

  factory SharafFeedbackItem.fromJson(Map<String, dynamic> json) {
    return SharafFeedbackItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      authorName: json['author_name']?.toString() ?? json['reviewer_name']?.toString(),
      reviewerRole: json['reviewer_role']?.toString() ?? 'کارگروه تخصصی',
      decision: json['decision']?.toString() ?? 'comment',
      feedbackText: json['feedback_text']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class SharafVersionItem {
  final int versionNumber;
  final String title;
  final String? changeSummary;
  final DateTime createdAt;
  final Map<String, dynamic> fieldsData;

  const SharafVersionItem({
    required this.versionNumber,
    required this.title,
    this.changeSummary,
    required this.createdAt,
    this.fieldsData = const {},
  });

  factory SharafVersionItem.fromJson(Map<String, dynamic> json) {
    return SharafVersionItem(
      versionNumber: json['version_number'] is int
          ? json['version_number'] as int
          : int.tryParse(json['version_number']?.toString() ?? '1') ?? 1,
      title: json['title']?.toString() ?? '',
      changeSummary: json['change_summary']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      fieldsData: json['fields_data'] is Map<String, dynamic>
          ? json['fields_data'] as Map<String, dynamic>
          : {},
    );
  }
}

class SharafRecordModel {
  final String id;
  final int userId;
  final String? authorName;
  final String issueId;
  final String? issueTitle;
  final String kind;
  final String title;
  final int version;
  final String status; // 'draft', 'submitted', 'reviewing', 'revise_requested', 'approved', 'packet_ready', 'archived'
  final String visibility; // 'group_only', 'public_summary', 'parliament_only'
  final Map<String, dynamic> fieldsData;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SharafFeedbackItem> feedbacks;
  final List<SharafVersionItem> versions;

  const SharafRecordModel({
    required this.id,
    required this.userId,
    this.authorName,
    required this.issueId,
    this.issueTitle,
    required this.kind,
    required this.title,
    this.version = 1,
    this.status = 'submitted',
    this.visibility = 'group_only',
    this.fieldsData = const {},
    required this.createdAt,
    required this.updatedAt,
    this.feedbacks = const [],
    this.versions = const [],
  });

  factory SharafRecordModel.fromJson(Map<String, dynamic> json) {
    var rawFields = json['fields_data'];
    Map<String, dynamic> parsedFields = {};
    if (rawFields is Map<String, dynamic>) {
      parsedFields = rawFields;
    }

    final rawFeedbacks = json['feedbacks'] as List<dynamic>? ?? [];
    final feedbacksList = rawFeedbacks
        .whereType<Map<String, dynamic>>()
        .map((f) => SharafFeedbackItem.fromJson(f))
        .toList();

    final rawVersions = json['versions'] as List<dynamic>? ?? [];
    final versionsList = rawVersions
        .whereType<Map<String, dynamic>>()
        .map((v) => SharafVersionItem.fromJson(v))
        .toList();

    return SharafRecordModel(
      id: json['id']?.toString() ?? json['record_id']?.toString() ?? '',
      userId: json['user_id'] is int
          ? json['user_id'] as int
          : int.tryParse(json['user_id']?.toString() ?? '0') ?? 0,
      authorName: json['author_name']?.toString(),
      issueId: json['issue_id']?.toString() ?? '',
      issueTitle: json['issue_title']?.toString(),
      kind: json['kind']?.toString() ?? 'research',
      title: json['title']?.toString() ?? '',
      version: json['version'] is int
          ? json['version'] as int
          : int.tryParse(json['version']?.toString() ?? '1') ?? 1,
      status: json['status']?.toString() ?? 'submitted',
      visibility: json['visibility']?.toString() ?? 'group_only',
      fieldsData: parsedFields,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      feedbacks: feedbacksList,
      versions: versionsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'issue_id': issueId,
      'issue_title': issueTitle,
      'kind': kind,
      'title': title,
      'version': version,
      'status': status,
      'visibility': visibility,
      'fields_data': fieldsData,
    };
  }

  bool get isDraft => status == 'draft';
  bool get isReviseRequested => status == 'revise_requested';
  bool get canEdit => isDraft || isReviseRequested;
  bool get isApproved => status == 'approved' || status == 'packet_ready';
  bool get isPacketReady => status == 'packet_ready';

  String? get attachmentUrl => fieldsData['attachment_url']?.toString();
  String? get attachmentName => fieldsData['attachment_name']?.toString();
  int? get attachmentSize => fieldsData['attachment_size'] is int
      ? fieldsData['attachment_size'] as int
      : int.tryParse(fieldsData['attachment_size']?.toString() ?? '');
  bool get hasAttachment => attachmentUrl != null && attachmentUrl!.isNotEmpty;
}
