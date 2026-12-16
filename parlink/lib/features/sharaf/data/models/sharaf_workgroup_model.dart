class SharafWorkgroupModel {
  final int id;
  final String issueId;
  final String nameFa;
  final String leadName;
  final int? leadUserId;
  final String? targetRole;
  final String status;
  final String? issueTitle;
  final String? commissionName;
  final int activeMembersCount;
  final String myMembershipStatus;
  final String? myWorkgroupRole;
  final String myApplicationStatus;
  final String? createdAt;
  final String? updatedAt;

  const SharafWorkgroupModel({
    required this.id,
    required this.issueId,
    required this.nameFa,
    required this.leadName,
    this.leadUserId,
    this.targetRole,
    this.status = 'active',
    this.issueTitle,
    this.commissionName,
    this.activeMembersCount = 0,
    this.myMembershipStatus = 'none',
    this.myWorkgroupRole,
    this.myApplicationStatus = 'none',
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => status == 'active';
  bool get isArchived => status == 'archived';
  bool get isMemberActive => myMembershipStatus == 'active';
  bool get isMemberSuspended => myMembershipStatus == 'suspended';
  bool get hasPendingApplication => myApplicationStatus == 'pending';

  factory SharafWorkgroupModel.fromJson(Map<String, dynamic> json) {
    return SharafWorkgroupModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      issueId: json['issue_id']?.toString() ?? '',
      nameFa: json['name_fa']?.toString() ?? '',
      leadName: json['lead_name']?.toString() ?? '',
      leadUserId: json['lead_user_id'] is int
          ? json['lead_user_id'] as int
          : int.tryParse(json['lead_user_id']?.toString() ?? ''),
      targetRole: json['target_role']?.toString(),
      status: json['status']?.toString() ?? 'active',
      issueTitle: json['issue_title']?.toString(),
      commissionName: json['commission_name']?.toString(),
      activeMembersCount: json['active_members_count'] is int
          ? json['active_members_count'] as int
          : int.tryParse(json['active_members_count']?.toString() ?? '0') ?? 0,
      myMembershipStatus: json['my_membership_status']?.toString() ?? 'none',
      myWorkgroupRole: json['my_workgroup_role']?.toString(),
      myApplicationStatus: json['my_application_status']?.toString() ?? 'none',
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'issue_id': issueId,
      'name_fa': nameFa,
      'lead_name': leadName,
      if (leadUserId != null) 'lead_user_id': leadUserId,
      'target_role': targetRole,
      'status': status,
      if (issueTitle != null) 'issue_title': issueTitle,
      if (commissionName != null) 'commission_name': commissionName,
      'active_members_count': activeMembersCount,
      'my_membership_status': myMembershipStatus,
      if (myWorkgroupRole != null) 'my_workgroup_role': myWorkgroupRole,
      'my_application_status': myApplicationStatus,
    };
  }
}
