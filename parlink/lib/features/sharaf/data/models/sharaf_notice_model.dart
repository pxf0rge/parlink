class SharafNoticeModel {
  final String id;
  final String title;
  final String body;
  final String type; // 'invitation', 'review', 'packet', 'quest'
  final String? issueId;
  final String? issueTitle;
  final String? actionUrl;
  final DateTime createdAt;
  final bool isRead;

  const SharafNoticeModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.issueId,
    this.issueTitle,
    this.actionUrl,
    required this.createdAt,
    this.isRead = false,
  });

  factory SharafNoticeModel.fromJson(Map<String, dynamic> json) {
    return SharafNoticeModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? json['task_description_fa']?.toString() ?? '',
      type: json['type']?.toString() ?? 'notice',
      issueId: json['issue_id']?.toString(),
      issueTitle: json['issue_title']?.toString() ?? json['title_fa']?.toString(),
      actionUrl: json['action_url']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isRead: json['is_read'] == true,
    );
  }
}
