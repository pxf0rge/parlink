/// «درخواست‌های رسانه‌ها» — مصاحبه/دیدار رسانه تأییدشده با نماینده.
library;

enum MediaInterviewKind {
  inPerson,
  phone,
  online,
  written;

  String get label => switch (this) {
        MediaInterviewKind.inPerson => 'حضوری',
        MediaInterviewKind.phone => 'تلفنی',
        MediaInterviewKind.online => 'برخط',
        MediaInterviewKind.written => 'مکتوب',
      };
}

enum MediaInterviewState {
  pending,
  approved,
  scheduled,
  rejected,
  published;

  String get label => switch (this) {
        MediaInterviewState.pending => 'در انتظار بررسی',
        MediaInterviewState.approved => 'تأیید شده',
        MediaInterviewState.scheduled => 'زمان تعیین شد',
        MediaInterviewState.rejected => 'رد شده',
        MediaInterviewState.published => 'منتشر شده',
      };

  bool get isOpen => this == MediaInterviewState.pending;
}

/// درخواست مصاحبه‌ای که رسانه از اپ شهروندان ارسال کرده است.
class MediaInterviewIncoming {
  const MediaInterviewIncoming({
    required this.id,
    required this.mediaName,
    required this.mediaTypeLabel,
    required this.kind,
    required this.subject,
    required this.status,
    required this.createdAtLabel,
    this.questions = '',
    this.preferredLabel = '',
    this.appointmentLabel = '',
    this.note = '',
  });

  final String id;
  final String mediaName;
  final String mediaTypeLabel;
  final MediaInterviewKind kind;
  final String subject;
  final MediaInterviewState status;
  final String createdAtLabel;
  final String questions;
  final String preferredLabel;
  final String appointmentLabel;
  final String note;

  MediaInterviewIncoming copyWith({
    MediaInterviewState? status,
    String? appointmentLabel,
    String? note,
  }) {
    return MediaInterviewIncoming(
      id: id,
      mediaName: mediaName,
      mediaTypeLabel: mediaTypeLabel,
      kind: kind,
      subject: subject,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      questions: questions,
      preferredLabel: preferredLabel,
      appointmentLabel: appointmentLabel ?? this.appointmentLabel,
      note: note ?? this.note,
    );
  }
}
