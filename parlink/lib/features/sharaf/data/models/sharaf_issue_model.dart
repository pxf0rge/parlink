class SharafIssueModel {
  final String id;
  final String titleFa;
  final String? subtitleFa;
  final String commissionName;
  final String? summaryFa;
  final String? descriptionFa;
  final String? targetRole;
  final bool isActive;
  final int workgroupsCount;
  final int invitationsCount;
  final int recordsCount;
  final int collaboratorsCount;
  final List<String> skills;
  final String? output;
  final String? owner;
  final String? visibility;
  final String? timeframe;
  final String? priorityLevel;
  final String? roleReasonFa;
  final String? userJoinStatus;

  const SharafIssueModel({
    required this.id,
    required this.titleFa,
    this.subtitleFa,
    required this.commissionName,
    this.summaryFa,
    this.descriptionFa,
    this.targetRole,
    this.isActive = true,
    this.workgroupsCount = 0,
    this.invitationsCount = 0,
    this.recordsCount = 0,
    this.collaboratorsCount = 0,
    this.skills = const [],
    this.output,
    this.owner,
    this.visibility,
    this.timeframe,
    this.priorityLevel,
    this.roleReasonFa,
    this.userJoinStatus,
  });

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '0') ?? 0;
  }

  static String? _nonEmptyString(dynamic value) {
    final s = value?.toString().trim();
    return (s != null && s.isNotEmpty) ? s : null;
  }

  factory SharafIssueModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final rawSkills = json['skills'] ?? json['skills_json'];
    List<String> skillsList = [];
    if (rawSkills is List) {
      skillsList = rawSkills
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    final summary = _nonEmptyString(json['summary_fa']) ??
        _nonEmptyString(json['summary']) ??
        _nonEmptyString(json['description_fa']) ??
        _nonEmptyString(json['subtitle_fa']);

    return SharafIssueModel(
      id: id,
      titleFa: json['title_fa']?.toString() ?? json['title']?.toString() ?? '',
      subtitleFa: _nonEmptyString(json['subtitle_fa']) ?? _nonEmptyString(json['subtitle']),
      commissionName:
          _nonEmptyString(json['commission_name']) ?? _nonEmptyString(json['topic']) ?? 'شبکه شرف',
      summaryFa: summary,
      descriptionFa:
          _nonEmptyString(json['description_fa']) ?? _nonEmptyString(json['description']) ?? summary,
      targetRole: _nonEmptyString(json['target_role']),
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == '1'),
      workgroupsCount: _parseInt(json['workgroups_count']),
      invitationsCount: _parseInt(json['invitations_count']),
      recordsCount: _parseInt(json['records_count']),
      collaboratorsCount: _parseInt(json['collaborators_count']),
      skills: skillsList,
      output: _nonEmptyString(json['expected_output_fa']) ?? _nonEmptyString(json['output']),
      owner: _nonEmptyString(json['owner_name_fa']) ?? _nonEmptyString(json['owner']),
      visibility: _nonEmptyString(json['visibility_note_fa']) ?? _nonEmptyString(json['visibility']),
      timeframe: _nonEmptyString(json['timeframe_fa']) ?? _nonEmptyString(json['timeframe']),
      priorityLevel: _nonEmptyString(json['priority_level']),
      roleReasonFa: _nonEmptyString(json['role_reason_fa']),
      userJoinStatus: _nonEmptyString(json['user_join_status']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title_fa': titleFa,
      'subtitle_fa': subtitleFa,
      'commission_name': commissionName,
      'summary_fa': summaryFa,
      'description_fa': descriptionFa,
      'target_role': targetRole,
      'is_active': isActive,
      'workgroups_count': workgroupsCount,
      'invitations_count': invitationsCount,
      'records_count': recordsCount,
      'collaborators_count': collaboratorsCount,
      'skills': skills,
      'output': output,
      'owner': owner,
      'visibility': visibility,
      'timeframe': timeframe,
      'priority_level': priorityLevel,
      'role_reason_fa': roleReasonFa,
      'user_join_status': userJoinStatus,
    };
  }

  static const List<SharafIssueModel> defaultDemoIssues = [
    SharafIssueModel(
      id: 'water',
      titleFa: 'کاهش هدررفت آب در شهرستان نمونه',
      commissionName: 'آب و محیط زیست',
      summaryFa: 'برای بررسی موانع اجرایی و ارائهٔ پیشنهادهای قابل‌بررسی، یک گروه چندتخصصی شکل می‌گیرد.',
      output: 'یادداشت مشترک دربارهٔ موانع و پیشنهادهای اجرایی',
      skills: ['پژوهش', 'حقوق', 'فناوری', 'تجربهٔ محلی'],
      owner: 'دبیر گروه آب و منابع طبیعی',
      visibility: 'اطلاعات عمومی مسئله؛ محتوای گروه مخصوص اعضاست.',
      timeframe: 'دو هفته پس از تشکیل گروه',
    ),
    SharafIssueModel(
      id: 'access',
      titleFa: 'دسترسی بهتر به فضاهای عمومی',
      commissionName: 'اجتماعی و شهری',
      summaryFa: 'شناخت تجربهٔ استفاده از فضای عمومی و پیشنهاد اقدام‌های قابل‌ارزیابی برای بهبود دسترسی.',
      output: 'گزارش کوتاه از مانع‌ها و پیشنهادها',
      skills: ['شهرسازی', 'حقوق', 'تجربهٔ میدانی'],
      owner: 'دبیر گروه اجتماعی و شهری',
      visibility: 'اطلاعات عمومی مسئله؛ نام و جزئیات شخصی افراد ثبت نمی‌شود.',
      timeframe: 'دو هفته پس از تشکیل گروه',
    ),
    SharafIssueModel(
      id: 'innovation',
      titleFa: 'موانع اجرای راهکارهای نوآورانه',
      commissionName: 'فناوری و کسب‌وکار',
      summaryFa: 'بررسی شرایط اجرای آزمایشی راهکارهای فناورانه و موانع اجرایی پیش روی مجموعه‌ها.',
      output: 'پیشنهاد یک اجرای آزمایشی محدود',
      skills: ['فناوری', 'ارزیابی', 'مدیریت'],
      owner: 'دبیر گروه فناوری و نوآوری',
      visibility: 'خلاصهٔ مسئله عمومی است؛ پیشنهاد تفصیلی برای مسئول بررسی ارسال می‌شود.',
      timeframe: 'دو هفته پس از تشکیل گروه',
    ),
  ];
}
