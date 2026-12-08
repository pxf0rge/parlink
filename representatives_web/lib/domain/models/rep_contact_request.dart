import 'package:parlink_representatives_web/domain/models/citizens.dart';

/// اولویت درخواست ارتباط شهروند با نماینده.
enum ContactPriority {
  normal,
  important,
  urgent;

  String get label => switch (this) {
        ContactPriority.normal => 'عادی',
        ContactPriority.important => 'مهم',
        ContactPriority.urgent => 'فوری',
      };

  int get sortOrder => switch (this) {
        ContactPriority.urgent => 0,
        ContactPriority.important => 1,
        ContactPriority.normal => 2,
      };
}

/// وضعیت رسیدگی دفتر نماینده به درخواست ارتباط.
enum ContactActionStatus {
  pending,
  accepted,
  needsInfo,
  rejected,
  scheduled;

  String get label => switch (this) {
        ContactActionStatus.pending => 'در انتظار بررسی',
        ContactActionStatus.accepted => 'پذیرفته شده',
        ContactActionStatus.needsInfo => 'نیازمند اطلاعات بیشتر',
        ContactActionStatus.rejected => 'رد شده',
        ContactActionStatus.scheduled => 'زمان ارتباط تعیین شد',
      };

  bool get isOpen =>
      this == ContactActionStatus.pending ||
      this == ContactActionStatus.needsInfo;
}

/// «درخواست‌های ارتباط» — شهروندان برای ملاقات/پیگیری با دفتر نماینده.
class RepContactRequest {
  const RepContactRequest({
    required this.id,
    required this.trackingNumber,
    required this.citizen,
    required this.subject,
    required this.description,
    required this.priority,
    required this.dateLabel,
    required this.status,
    this.scheduledTimeLabel,
    this.notes = const [],
  });

  final String id;
  final String trackingNumber;
  final Citizen citizen;
  final String subject;
  final String description;
  final ContactPriority priority;
  final String dateLabel;
  final ContactActionStatus status;
  final String? scheduledTimeLabel;

  /// گزارش‌های اقدام دفتر (نمایشی).
  final List<String> notes;

  RepContactRequest copyWith({
    ContactActionStatus? status,
    String? scheduledTimeLabel,
    List<String>? notes,
  }) {
    return RepContactRequest(
      id: id,
      trackingNumber: trackingNumber,
      citizen: citizen,
      subject: subject,
      description: description,
      priority: priority,
      dateLabel: dateLabel,
      status: status ?? this.status,
      scheduledTimeLabel: scheduledTimeLabel ?? this.scheduledTimeLabel,
      notes: notes ?? this.notes,
    );
  }
}
