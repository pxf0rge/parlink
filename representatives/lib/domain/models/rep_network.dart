import 'package:flutter/material.dart';

/// شبکه نمایندگان — گروه‌های گفتگو با دامنه جغرافیایی.
enum RepNetworkScope {
  /// نمایندگان همان حوزه انتخابیه (شهر / شهرستان / روستا)
  district,

  /// نمایندگان همان استان
  province,

  /// همه نمایندگان سراسر ایران
  national,
}

extension RepNetworkScopeX on RepNetworkScope {
  String get label => switch (this) {
        RepNetworkScope.district => 'هم‌حوزه‌ای‌ها',
        RepNetworkScope.province => 'نمایندگان استان',
        RepNetworkScope.national => 'کل نمایندگان',
      };

  String get shortLabel => switch (this) {
        RepNetworkScope.district => 'هم‌حوزه',
        RepNetworkScope.province => 'استان',
        RepNetworkScope.national => 'کل کشور',
      };

  IconData get icon => switch (this) {
        RepNetworkScope.district => Icons.location_city_rounded,
        RepNetworkScope.province => Icons.map_outlined,
        RepNetworkScope.national => Icons.public_rounded,
      };
}

/// نوع محتوای پیام.
enum RepNetworkMessageKind {
  text,
  image,
  video,
}

/// وضعیت تحویل / سین برای پیام‌های خودم.
enum RepMessageReceipt {
  /// ارسال شده (تیک خاکستری)
  sent,

  /// به سرور رسیده
  delivered,

  /// توسط دیگران دیده شده
  seen,
}

/// اتاق گفتگوی گروهی شبکه نمایندگان.
class RepNetworkRoom {
  const RepNetworkRoom({
    required this.id,
    required this.scope,
    required this.title,
    required this.subtitle,
    required this.memberCount,
    this.unread = 0,
    this.lastPreview = '',
    this.lastTimeLabel = '',
  });

  final String id;
  final RepNetworkScope scope;
  final String title;
  final String subtitle;
  final int memberCount;
  final int unread;
  final String lastPreview;
  final String lastTimeLabel;

  RepNetworkRoom copyWith({
    int? unread,
    String? lastPreview,
    String? lastTimeLabel,
    int? memberCount,
  }) {
    return RepNetworkRoom(
      id: id,
      scope: scope,
      title: title,
      subtitle: subtitle,
      memberCount: memberCount ?? this.memberCount,
      unread: unread ?? this.unread,
      lastPreview: lastPreview ?? this.lastPreview,
      lastTimeLabel: lastTimeLabel ?? this.lastTimeLabel,
    );
  }
}

/// پیش‌نمایش پیام پاسخ‌داده‌شده.
class RepNetworkReplyPreview {
  const RepNetworkReplyPreview({
    required this.id,
    required this.authorName,
    required this.snippet,
    this.kind = RepNetworkMessageKind.text,
  });

  final String id;
  final String authorName;
  final String snippet;
  final RepNetworkMessageKind kind;
}

/// یک پیام در شبکه نمایندگان.
class RepNetworkMessage {
  const RepNetworkMessage({
    required this.id,
    required this.roomId,
    required this.authorId,
    required this.authorName,
    required this.authorDistrict,
    required this.kind,
    required this.timeLabel,
    required this.isMine,
    this.body = '',
    this.localMediaPath,
    this.mediaAsset,
    this.replyTo,
    this.receipt = RepMessageReceipt.sent,
    this.seenByCount = 0,
    this.seenByNames = const [],
  });

  final String id;
  final String roomId;
  final String authorId;
  final String authorName;
  final String authorDistrict;
  final RepNetworkMessageKind kind;
  final String timeLabel;
  final bool isMine;
  final String body;

  /// مسیر محلی فایل انتخاب‌شده (گالری) برای دمو.
  final String? localMediaPath;

  /// دارایی نمایشی از assets (برای پیام‌های seed).
  final String? mediaAsset;

  final RepNetworkReplyPreview? replyTo;
  final RepMessageReceipt receipt;
  final int seenByCount;
  final List<String> seenByNames;

  bool get hasMedia =>
      kind == RepNetworkMessageKind.image || kind == RepNetworkMessageKind.video;

  String get previewText {
    if (body.trim().isNotEmpty) return body.trim();
    return switch (kind) {
      RepNetworkMessageKind.image => '📷 تصویر',
      RepNetworkMessageKind.video => '🎬 ویدیو',
      RepNetworkMessageKind.text => '',
    };
  }

  RepNetworkMessage copyWith({
    RepMessageReceipt? receipt,
    int? seenByCount,
    List<String>? seenByNames,
    String? body,
    RepNetworkReplyPreview? replyTo,
  }) {
    return RepNetworkMessage(
      id: id,
      roomId: roomId,
      authorId: authorId,
      authorName: authorName,
      authorDistrict: authorDistrict,
      kind: kind,
      timeLabel: timeLabel,
      isMine: isMine,
      body: body ?? this.body,
      localMediaPath: localMediaPath,
      mediaAsset: mediaAsset,
      replyTo: replyTo ?? this.replyTo,
      receipt: receipt ?? this.receipt,
      seenByCount: seenByCount ?? this.seenByCount,
      seenByNames: seenByNames ?? this.seenByNames,
    );
  }
}
