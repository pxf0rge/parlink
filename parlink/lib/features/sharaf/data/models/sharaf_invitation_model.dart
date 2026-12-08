class SharafInvitationModel {
  final int id;
  final String issueId;
  final String? issueTitle;
  final String? commissionName;
  final String? ownerNameFa;
  final String? timeframeFa;
  final String targetRoleId;
  final String titleFa;
  final String taskDescriptionFa;
  final String requiredSkills;
  final String status;
  final String? expiresAt;
  final String? userJoinStatus;

  const SharafInvitationModel({
    required this.id,
    required this.issueId,
    this.issueTitle,
    this.commissionName,
    this.ownerNameFa,
    this.timeframeFa,
    required this.targetRoleId,
    required this.titleFa,
    required this.taskDescriptionFa,
    required this.requiredSkills,
    this.status = 'open',
    this.expiresAt,
    this.userJoinStatus,
  });

  factory SharafInvitationModel.fromJson(Map<String, dynamic> json) {
    return SharafInvitationModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      issueId: json['issue_id']?.toString() ?? '',
      issueTitle: json['issue_title']?.toString() ?? json['issue_title_fa']?.toString(),
      commissionName: json['commission_name']?.toString(),
      ownerNameFa: json['owner_name_fa']?.toString(),
      timeframeFa: json['timeframe_fa']?.toString(),
      targetRoleId: json['target_role_id']?.toString() ?? 'specialist',
      titleFa: json['title_fa']?.toString() ?? '',
      taskDescriptionFa: json['task_description_fa']?.toString() ?? '',
      requiredSkills: json['required_skills']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      expiresAt: json['expires_at']?.toString(),
      userJoinStatus: json['user_join_status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'issue_id': issueId,
      'issue_title': issueTitle,
      'commission_name': commissionName,
      'owner_name_fa': ownerNameFa,
      'timeframe_fa': timeframeFa,
      'target_role_id': targetRoleId,
      'title_fa': titleFa,
      'task_description_fa': taskDescriptionFa,
      'required_skills': requiredSkills,
      'status': status,
      'expires_at': expiresAt,
      'user_join_status': userJoinStatus,
    };
  }
}
