class SharafWorkgroupModel {
  final int id;
  final String issueId;
  final String nameFa;
  final String leadName;
  final String? targetRole;
  final String status;

  const SharafWorkgroupModel({
    required this.id,
    required this.issueId,
    required this.nameFa,
    required this.leadName,
    this.targetRole,
    this.status = 'active',
  });

  factory SharafWorkgroupModel.fromJson(Map<String, dynamic> json) {
    return SharafWorkgroupModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      issueId: json['issue_id']?.toString() ?? '',
      nameFa: json['name_fa']?.toString() ?? '',
      leadName: json['lead_name']?.toString() ?? '',
      targetRole: json['target_role']?.toString(),
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'issue_id': issueId,
      'name_fa': nameFa,
      'lead_name': leadName,
      'target_role': targetRole,
      'status': status,
    };
  }
}
