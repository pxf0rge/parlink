import 'package:parlink_representatives_web/domain/enums.dart';

/// اعلان نمایشی.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.read = false,
    this.refKind = '',
    this.refId = '',
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final String timeLabel;
  final bool read;

  /// مسیر نمایشی: نوع مرجع ('request' | 'suggestion' | 'conversation' |
  /// 'activity' | 'promise' | 'contact' | 'media')
  final String refKind;
  final String refId;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      category: category,
      title: title,
      body: body,
      timeLabel: timeLabel,
      read: read ?? this.read,
      refKind: refKind,
      refId: refId,
    );
  }
}
