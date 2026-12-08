import 'package:parlink/core/utils/persian_digits.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

enum MeetingMethod {
  inPerson('in_person', 'ملاقات حضوری', 'حضور در دفتر ارتباطات مردمی نماینده'),
  phone('phone', 'گفتگوی تلفنی', 'تماس مستقیم تلفنی با مسئول دفتر یا نماینده'),
  online('online', 'دیدار ویدیویی برخط', 'اتصال امن به لابی مجازی اختصاصی');

  const MeetingMethod(this.value, this.label, this.description);
  final String value;
  final String label;
  final String description;

  static MeetingMethod fromString(String? val) {
    return switch (val) {
      'phone' => MeetingMethod.phone,
      'online' => MeetingMethod.online,
      _ => MeetingMethod.inPerson,
    };
  }
}

enum MeetingStatus {
  pending('pending', 'در انتظار بررسی', 0xFFFEF3C7, 0xFFD97706),
  awaitingUser('awaiting_user', 'منتظر پاسخ شما', 0xFFE0E7FF, 0xFF4338CA),
  confirmed('confirmed', 'قطعی و تأییدشده', 0xFFDCFCE7, 0xFF15803D),
  cancelled('cancelled', 'لغوشده', 0xFFFFE4E6, 0xFFBE123C),
  completed('completed', 'برگزارشده', 0xFFF1F5F9, 0xFF475569);

  const MeetingStatus(this.value, this.label, this.bgCode, this.fgCode);
  final String value;
  final String label;
  final int bgCode;
  final int fgCode;

  static MeetingStatus fromString(String? val) {
    return switch (val) {
      'awaiting_user' => MeetingStatus.awaitingUser,
      'confirmed' => MeetingStatus.confirmed,
      'cancelled' => MeetingStatus.cancelled,
      'completed' => MeetingStatus.completed,
      _ => MeetingStatus.pending,
    };
  }
}

class MeetingLogItem {
  final int id;
  final String action;
  final String? description;
  final String? createdAt;

  const MeetingLogItem({
    required this.id,
    required this.action,
    this.description,
    this.createdAt,
  });

  factory MeetingLogItem.fromJson(Map<String, dynamic> json) {
    return MeetingLogItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      action: json['action']?.toString() ?? '',
      description: json['description']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class MeetingItem {
  final int id;
  final String requestNumber;
  final MeetingMethod method;
  final MeetingStatus status;
  final String subject;
  final String? note;
  final String? attachmentUrl;
  final String? meetingDay;
  final String? meetingSlot;
  final String? offeredDay;
  final String? offeredSlot;
  final String? deadlineAt;
  final String? coordinatorName;
  final String? coordinatorPhone;
  final String? locationAddress;
  final String? onlineLobbyRoom;
  final String? cancelReason;
  final String? rescheduleReason;
  final bool reminderEnabled;
  final String? repName;
  final String? repAvatarUrl;
  final String? createdAt;
  final List<MeetingLogItem> logs;

  const MeetingItem({
    required this.id,
    required this.requestNumber,
    required this.method,
    required this.status,
    required this.subject,
    this.note,
    this.attachmentUrl,
    this.meetingDay,
    this.meetingSlot,
    this.offeredDay,
    this.offeredSlot,
    this.deadlineAt,
    this.coordinatorName,
    this.coordinatorPhone,
    this.locationAddress,
    this.onlineLobbyRoom,
    this.cancelReason,
    this.rescheduleReason,
    this.reminderEnabled = true,
    this.repName,
    this.repAvatarUrl,
    this.createdAt,
    this.logs = const [],
  });

  String get requestNumberFa => PersianDigits.toPersian(requestNumber);

  String get displayMeetingDay {
    final d = meetingDay;
    if (d == null || d.trim().isEmpty) return 'تعیین‌نشده';
    final trimmed = d.trim();
    final dt = DateTime.tryParse(trimmed);
    if (dt != null) {
      final j = Jalali.fromDateTime(dt);
      return '${j.formatter.wN}، ${toPersianDigits('${j.day}')} ${j.formatter.mN} ${toPersianDigits('${j.year}')}';
    }
    return trimmed;
  }

  String get displayOfferedDay {
    final d = offeredDay;
    if (d == null || d.trim().isEmpty) return '';
    final trimmed = d.trim();
    final dt = DateTime.tryParse(trimmed);
    if (dt != null) {
      final j = Jalali.fromDateTime(dt);
      return '${j.formatter.wN}، ${toPersianDigits('${j.day}')} ${j.formatter.mN} ${toPersianDigits('${j.year}')}';
    }
    return trimmed;
  }

  factory MeetingItem.fromJson(Map<String, dynamic> json) {
    final repFirst = json['rep_first_name']?.toString() ?? '';
    final repLast = json['rep_last_name']?.toString() ?? '';
    final fullRep = '$repFirst $repLast'.trim();

    final rawLogs = json['logs'] as List<dynamic>? ?? const [];
    final parsedLogs = rawLogs
        .whereType<Map<String, dynamic>>()
        .map(MeetingLogItem.fromJson)
        .toList();

    return MeetingItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      requestNumber: json['request_number']?.toString() ?? '${json['id'] ?? ''}',
      method: MeetingMethod.fromString(json['method']?.toString()),
      status: MeetingStatus.fromString(json['status']?.toString()),
      subject: json['subject']?.toString() ?? 'ملاقات با نماینده',
      note: json['note']?.toString(),
      attachmentUrl: json['attachment_url']?.toString(),
      meetingDay: json['meeting_day']?.toString(),
      meetingSlot: json['meeting_slot']?.toString(),
      offeredDay: json['offered_day']?.toString(),
      offeredSlot: json['offered_slot']?.toString(),
      deadlineAt: json['deadline_at']?.toString(),
      coordinatorName: json['coordinator_name']?.toString() ?? 'دفتر ارتباطات مردمی',
      coordinatorPhone: json['coordinator_phone']?.toString() ?? '۰۲۱-۳۹۹۳۱',
      locationAddress: json['location_address']?.toString() ?? 'تهران، بهارستان، ساختمان مراجعات مردمی',
      onlineLobbyRoom: json['online_lobby_room']?.toString(),
      cancelReason: json['cancel_reason']?.toString(),
      rescheduleReason: json['reschedule_reason']?.toString(),
      reminderEnabled: json['reminder_enabled'] == 1 || json['reminder_enabled'] == true,
      repName: fullRep.isNotEmpty ? fullRep : 'نماینده حوزه انتخابیه',
      repAvatarUrl: json['rep_avatar_url']?.toString(),
      createdAt: json['created_at']?.toString(),
      logs: parsedLogs,
    );
  }
}
