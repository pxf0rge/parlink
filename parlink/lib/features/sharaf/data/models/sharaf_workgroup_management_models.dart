int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

class SharafWorkgroupApplicationModel {
  final int id;
  final int workgroupId;
  final int userId;
  final String? workgroupName;
  final String? issueId;
  final String? issueTitle;
  final String? fullName;
  final String? roleId;
  final String? organization;
  final String? jobTitle;
  final String? message;
  final String status;
  final int? reviewedBy;
  final String? reviewedAt;
  final String? rejectionReason;
  final String createdAt;
  final String? updatedAt;

  const SharafWorkgroupApplicationModel({
    required this.id,
    required this.workgroupId,
    required this.userId,
    this.workgroupName,
    this.issueId,
    this.issueTitle,
    this.fullName,
    this.roleId,
    this.organization,
    this.jobTitle,
    this.message,
    this.status = 'pending',
    this.reviewedBy,
    this.reviewedAt,
    this.rejectionReason,
    this.createdAt = '',
    this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';

  factory SharafWorkgroupApplicationModel.fromJson(Map<String, dynamic> json) {
    return SharafWorkgroupApplicationModel(
      id: _parseInt(json['id']),
      workgroupId: _parseInt(json['workgroup_id']),
      userId: _parseInt(json['user_id']),
      workgroupName: json['workgroup_name']?.toString(),
      issueId: json['issue_id']?.toString(),
      issueTitle: json['issue_title']?.toString(),
      fullName: json['full_name']?.toString(),
      roleId: json['role_id']?.toString(),
      organization: json['organization']?.toString(),
      jobTitle: json['job_title']?.toString(),
      message: json['message']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      reviewedBy: _parseNullableInt(json['reviewed_by']),
      reviewedAt: json['reviewed_at']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'workgroup_id': workgroupId,
    'user_id': userId,
    'workgroup_name': workgroupName,
    'issue_id': issueId,
    'issue_title': issueTitle,
    'full_name': fullName,
    'role_id': roleId,
    'organization': organization,
    'job_title': jobTitle,
    'message': message,
    'status': status,
    'reviewed_by': reviewedBy,
    'reviewed_at': reviewedAt,
    'rejection_reason': rejectionReason,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

class SharafWorkgroupInvitationModel {
  final int id;
  final int workgroupId;
  final int inviterUserId;
  final int targetUserId;
  final String targetRole;
  final String? message;
  final String status;
  final String expiresAt;
  final String? respondedAt;
  final String createdAt;
  final String? workgroupName;
  final String? issueId;
  final String? issueTitle;
  final String? inviterName;
  final String? targetName;
  final String? targetGlobalRole;

  const SharafWorkgroupInvitationModel({
    required this.id,
    required this.workgroupId,
    required this.inviterUserId,
    required this.targetUserId,
    this.targetRole = 'member',
    this.message,
    this.status = 'pending',
    this.expiresAt = '',
    this.respondedAt,
    this.createdAt = '',
    this.workgroupName,
    this.issueId,
    this.issueTitle,
    this.inviterName,
    this.targetName,
    this.targetGlobalRole,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isDeclined => status == 'declined';
  bool get isExpired => status == 'expired';
  bool get isRevoked => status == 'revoked';

  factory SharafWorkgroupInvitationModel.fromJson(Map<String, dynamic> json) {
    return SharafWorkgroupInvitationModel(
      id: _parseInt(json['id']),
      workgroupId: _parseInt(json['workgroup_id']),
      inviterUserId: _parseInt(json['inviter_user_id']),
      targetUserId: _parseInt(json['target_user_id']),
      targetRole: json['target_role']?.toString() ?? 'member',
      message: json['message']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      expiresAt: json['expires_at']?.toString() ?? '',
      respondedAt: json['responded_at']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
      workgroupName: json['workgroup_name']?.toString(),
      issueId: json['issue_id']?.toString(),
      issueTitle: json['issue_title']?.toString(),
      inviterName: json['inviter_name']?.toString(),
      targetName: json['target_name']?.toString(),
      targetGlobalRole: json['target_global_role']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'workgroup_id': workgroupId,
    'inviter_user_id': inviterUserId,
    'target_user_id': targetUserId,
    'target_role': targetRole,
    'message': message,
    'status': status,
    'expires_at': expiresAt,
    'responded_at': respondedAt,
    'created_at': createdAt,
    'workgroup_name': workgroupName,
    'issue_id': issueId,
    'issue_title': issueTitle,
    'inviter_name': inviterName,
    'target_name': targetName,
    'target_global_role': targetGlobalRole,
  };
}

class SharafWorkgroupMemberModel {
  final int membershipId;
  final int userId;
  final String displayName;
  final String workgroupRole;
  final String status;
  final String joinedAt;
  final String? organization;
  final String? jobTitle;

  const SharafWorkgroupMemberModel({
    required this.membershipId,
    required this.userId,
    required this.displayName,
    this.workgroupRole = 'member',
    this.status = 'active',
    this.joinedAt = '',
    this.organization,
    this.jobTitle,
  });

  bool get isLead => workgroupRole == 'lead';
  bool get isActive => status == 'active';
  bool get isSuspended => status == 'suspended';

  factory SharafWorkgroupMemberModel.fromJson(Map<String, dynamic> json) {
    return SharafWorkgroupMemberModel(
      membershipId: _parseInt(json['membership_id']),
      userId: _parseInt(json['user_id']),
      displayName:
          json['display_name']?.toString() ??
          json['full_name']?.toString() ??
          'عضو',
      workgroupRole:
          json['workgroup_role']?.toString() ??
          json['role']?.toString() ??
          'member',
      status: json['status']?.toString() ?? 'active',
      joinedAt: json['joined_at']?.toString() ?? '',
      organization: json['organization']?.toString(),
      jobTitle: json['job_title']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'membership_id': membershipId,
    'user_id': userId,
    'display_name': displayName,
    'workgroup_role': workgroupRole,
    'status': status,
    'joined_at': joinedAt,
    'organization': organization,
    'job_title': jobTitle,
  };
}
