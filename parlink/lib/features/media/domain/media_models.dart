/// مدل‌های بخش «رسانه» — سازمان‌های خبری تأییدشده و محتوای آن‌ها.
library;

import 'package:flutter/material.dart';

enum MediaType {
  newsAgency,
  newspaper,
  webNews,
  publication,
  magazine,
  radio,
  tv,
  local,
  other;

  String get label => switch (this) {
        MediaType.newsAgency => 'خبرگزاری',
        MediaType.newspaper => 'روزنامه',
        MediaType.webNews => 'پایگاه خبری',
        MediaType.publication => 'نشریه',
        MediaType.magazine => 'مجله',
        MediaType.radio => 'رادیو',
        MediaType.tv => 'تلویزیون',
        MediaType.local => 'رسانه محلی',
        MediaType.other => 'سایر',
      };
}

enum MediaVerificationStatus {
  pending,
  verified,
  needsChanges,
  rejected,
  expired;

  String get label => switch (this) {
        MediaVerificationStatus.pending => 'در انتظار تأیید',
        MediaVerificationStatus.verified => 'تأیید شده',
        MediaVerificationStatus.needsChanges => 'نیازمند اصلاح اطلاعات',
        MediaVerificationStatus.rejected => 'رد شده',
        MediaVerificationStatus.expired => 'منقضی شده',
      };
}

/// یک سازمان رسانه‌ای (حساب تأییدشده یا در حال ثبت).
class MediaOrganization {
  const MediaOrganization({
    required this.id,
    required this.name,
    required this.type,
    required this.province,
    required this.city,
    required this.managerName,
    this.licenseNumber = '',
    this.licenseIssuer = '',
    this.licenseExpiryLabel = '',
    this.licensePath,
    this.description = '',
    this.logoColorIndex = 0,
    this.logoUrl,
    this.verified = false,
    this.postsCount = 0,
    this.remoteId,
  });

  final String id;
  final String name;
  final MediaType type;
  final String province;
  final String city;
  final String managerName;
  final String licenseNumber;
  final String licenseIssuer;
  final String licenseExpiryLabel;
  final String? licensePath;
  final String description;
  final int logoColorIndex;
  final String? logoUrl;
  final bool verified;
  final int postsCount;

  /// شناسه ردیف در سرور — برای ثبت‌نام/تأیید/محتوا از همین استفاده می‌شود.
  final int? remoteId;

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'م';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  String get locationLabel => '$province · $city';

  MediaOrganization copyWith({
    bool? verified,
    int? postsCount,
    String? logoUrl,
    String? licensePath,
  }) {
    return MediaOrganization(
      id: id,
      name: name,
      type: type,
      province: province,
      city: city,
      managerName: managerName,
      licenseNumber: licenseNumber,
      licenseIssuer: licenseIssuer,
      licenseExpiryLabel: licenseExpiryLabel,
      licensePath: licensePath ?? this.licensePath,
      description: description,
      logoColorIndex: logoColorIndex,
      logoUrl: logoUrl ?? this.logoUrl,
      verified: verified ?? this.verified,
      postsCount: postsCount ?? this.postsCount,
      remoteId: remoteId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'province': province,
        'city': city,
        'managerName': managerName,
        'licenseNumber': licenseNumber,
        'licenseIssuer': licenseIssuer,
        'licenseExpiryLabel': licenseExpiryLabel,
        'licensePath': licensePath,
        'description': description,
        'logoColorIndex': logoColorIndex,
        'logoUrl': logoUrl,
        'verified': verified,
        'postsCount': postsCount,
        'remoteId': remoteId,
      };

  factory MediaOrganization.fromJson(Map<String, dynamic> json) =>
      MediaOrganization(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        type: MediaType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => MediaType.other,
        ),
        province: (json['province'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        managerName: (json['managerName'] ?? '').toString(),
        licenseNumber: (json['licenseNumber'] ?? '').toString(),
        licenseIssuer: (json['licenseIssuer'] ?? '').toString(),
        licenseExpiryLabel: (json['licenseExpiryLabel'] ?? '').toString(),
        licensePath: json['licensePath']?.toString(),
        description: (json['description'] ?? '').toString(),
        logoColorIndex: (json['logoColorIndex'] as num?)?.toInt() ?? 0,
        logoUrl: json['logoUrl']?.toString(),
        verified: json['verified'] == true,
        postsCount: (json['postsCount'] as num?)?.toInt() ?? 0,
        remoteId: (json['remoteId'] as num?)?.toInt(),
      );
}

/// ثبت‌نام/وضعیت رسانه کاربر (حساب نمایشی).
class MediaRegistration {
  const MediaRegistration({
    required this.organization,
    required this.status,
    required this.submittedDateLabel,
    this.licenseDocumentLabel = '',
    this.licenseDocumentUrl,
    this.statusNote = '',
  });

  final MediaOrganization organization;
  final MediaVerificationStatus status;
  final String submittedDateLabel;
  final String licenseDocumentLabel;
  final String? licenseDocumentUrl;
  final String statusNote;

  MediaRegistration copyWith({
    MediaOrganization? organization,
    MediaVerificationStatus? status,
    String? statusNote,
    String? licenseDocumentUrl,
  }) {
    return MediaRegistration(
      organization: organization ?? this.organization,
      status: status ?? this.status,
      submittedDateLabel: submittedDateLabel,
      licenseDocumentLabel: licenseDocumentLabel,
      licenseDocumentUrl: licenseDocumentUrl ?? this.licenseDocumentUrl,
      statusNote: statusNote ?? this.statusNote,
    );
  }
}

/// محتوای منتشرشده توسط رسانه در «شبکه افراد».
class MediaPost {
  const MediaPost({
    required this.id,
    required this.mediaId,
    required this.mediaName,
    required this.body,
    required this.dateLabel,
    required this.city,
    this.mediaLogoUrl,
    this.likes = 0,
    this.likedByMe = false,
    this.verified = true,
  });

  final String id;
  final String mediaId;
  final String mediaName;
  final String body;
  final String dateLabel;
  final String city;
  final String? mediaLogoUrl;
  final int likes;
  final bool likedByMe;
  final bool verified;

  MediaPost copyWith({
    int? likes,
    bool? likedByMe,
    bool? verified,
    String? mediaLogoUrl,
  }) {
    return MediaPost(
      id: id,
      mediaId: mediaId,
      mediaName: mediaName,
      body: body,
      dateLabel: dateLabel,
      city: city,
      mediaLogoUrl: mediaLogoUrl ?? this.mediaLogoUrl,
      likes: likes ?? this.likes,
      likedByMe: likedByMe ?? this.likedByMe,
      verified: verified ?? this.verified,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaId': mediaId,
        'mediaName': mediaName,
        'body': body,
        'dateLabel': dateLabel,
        'city': city,
        'mediaLogoUrl': mediaLogoUrl,
        'likes': likes,
        'likedByMe': likedByMe,
        'verified': verified,
      };

  factory MediaPost.fromJson(Map<String, dynamic> json) => MediaPost(
        id: (json['id'] ?? '').toString(),
        mediaId: (json['mediaId'] ?? '').toString(),
        mediaName: (json['mediaName'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        dateLabel: (json['dateLabel'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
        mediaLogoUrl: json['mediaLogoUrl']?.toString(),
        likes: (json['likes'] as num?)?.toInt() ?? 0,
        likedByMe: json['likedByMe'] == true,
        verified: json['verified'] != false,
      );
}

/// نوع دیدار/مصاحبه رسانه با نماینده.
enum InterviewType {
  inPerson,
  phone,
  online,
  written;

  String get label => switch (this) {
        InterviewType.inPerson => 'دیدار حضوری',
        InterviewType.phone => 'تلفنی',
        InterviewType.online => 'برخط',
        InterviewType.written => 'مکتوب',
      };

  IconData get icon => switch (this) {
        InterviewType.inPerson => Icons.meeting_room_rounded,
        InterviewType.phone => Icons.call_rounded,
        InterviewType.online => Icons.videocam_rounded,
        InterviewType.written => Icons.edit_note_rounded,
      };

  static InterviewType fromKey(String key) => switch (key) {
        'phone' => InterviewType.phone,
        'online' => InterviewType.online,
        'written' => InterviewType.written,
        _ => InterviewType.inPerson,
      };

  String get key => switch (this) {
        InterviewType.inPerson => 'in_person',
        InterviewType.phone => 'phone',
        InterviewType.online => 'online',
        InterviewType.written => 'written',
      };
}

/// وضعیت درخواست مصاحبه — انتشار فقط پس از تأیید نماینده.
enum MediaInterviewStatus {
  pending,
  approved,
  scheduled,
  rejected,
  published;

  String get label => switch (this) {
        MediaInterviewStatus.pending => 'در انتظار بررسی نماینده',
        MediaInterviewStatus.approved => 'تأیید شده — قابل انتشار',
        MediaInterviewStatus.scheduled => 'زمان مصاحبه تعیین شد',
        MediaInterviewStatus.rejected => 'رد شده',
        MediaInterviewStatus.published => 'منتشر شد',
      };

  static MediaInterviewStatus fromKey(String key) => switch (key) {
        'approved' => MediaInterviewStatus.approved,
        'scheduled' => MediaInterviewStatus.scheduled,
        'rejected' => MediaInterviewStatus.rejected,
        'published' => MediaInterviewStatus.published,
        _ => MediaInterviewStatus.pending,
      };
}

/// خلاصه صفحه عمومی یک نماینده — برای انتخاب در فرم مصاحبه.
class RepPageSummary {
  const RepPageSummary({
    required this.id,
    required this.fullName,
    this.domainLabel = '',
    this.followerCount = 0,
  });

  final String id;
  final String fullName;
  final String domainLabel;
  final int followerCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is RepPageSummary && other.id == id;

  @override
  int get hashCode => id.hashCode;

  static RepPageSummary fromJson(Map<String, dynamic> j) {
    final id = (j['rep_user_id'] as num?)?.toInt() ?? 0;
    final first = (j['first_name'] ?? '').toString();
    final last = (j['last_name'] ?? '').toString();
    return RepPageSummary(
      id: '$id',
      fullName: '$first $last'.trim(),
      domainLabel: (j['domain_label'] ?? '').toString(),
      followerCount: (j['follower_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// درخواست مصاحبه/دیدار رسانه با نماینده.
class MediaInterviewRequest {
  const MediaInterviewRequest({
    required this.id,
    required this.type,
    required this.subject,
    required this.status,
    required this.createdAtLabel,
    this.repUserId = '',
    this.representativeName = '',
    this.questions = '',
    this.preferredLabel = '',
    this.appointmentLabel = '',
    this.repNote = '',
  });

  final String id;
  final InterviewType type;
  final String subject;
  final MediaInterviewStatus status;
  final String createdAtLabel;

  /// شناسه کاربر نماینده روی سرور — برای ثبت درخواست.
  final String repUserId;
  final String representativeName;
  final String questions;
  final String preferredLabel;
  final String appointmentLabel;
  final String repNote;

  /// نماینده تأیید کرده و می‌توان مصاحبه را منتشر کرد.
  bool get canPublish =>
      status == MediaInterviewStatus.approved ||
      status == MediaInterviewStatus.scheduled;

  /// درخواست واقعی سرور است (نه دموی محلی).
  bool get isRemote =>
      !id.contains('local') &&
      id.startsWith('interview-') &&
      int.tryParse(id.replaceAll(RegExp(r'[^0-9]'), '')) != null;

  MediaInterviewRequest copyWith({MediaInterviewStatus? status}) {
    return MediaInterviewRequest(
      id: id,
      type: type,
      subject: subject,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      repUserId: repUserId,
      representativeName: representativeName,
      questions: questions,
      preferredLabel: preferredLabel,
      appointmentLabel: appointmentLabel,
      repNote: repNote,
    );
  }
}
