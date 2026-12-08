import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';

/// یک رویداد در «چرخه رسیدگی» به درخواست.
class TimelineEvent {
  const TimelineEvent({
    required this.title,
    required this.dateLabel,
    this.description = '',
    this.kind = TimelineKind.status,
  });

  final String title;
  final String dateLabel;
  final String description;
  final TimelineKind kind;
}

/// پاسخ‌های ثبت‌شده برای شهروند.
class ResponseEntry {
  const ResponseEntry({
    required this.text,
    required this.dateLabel,
    this.author = 'دفتر نماینده',
  });

  final String text;
  final String dateLabel;
  final String author;
}

/// یادداشت داخلی دفتر (فقط برای نماینده قابل مشاهده است).
class NoteEntry {
  const NoteEntry({required this.text, required this.dateLabel});

  final String text;
  final String dateLabel;
}

/// پیوست نمایشی.
class Attachment {
  const Attachment({
    required this.name,
    required this.sizeLabel,
    this.icon = 0,
  });

  final String name;
  final String sizeLabel;

  /// 0 = تصویر، 1 = سند، 2 = صدا/ویدئو
  final int icon;
}

/// درخواست شهروند — داده نمایشی محلی.
class CitizenRequest {
  const CitizenRequest({
    required this.id,
    required this.citizen,
    required this.title,
    required this.description,
    required this.category,
    required this.dateLabel,
    required this.timeAgo,
    required this.status,
    this.location = '',
    this.attachments = const [],
    this.timeline = const [],
    this.responses = const [],
    this.notes = const [],
    this.referredTo = '',
  });

  final String id;
  final Citizen citizen;
  final String title;
  final String description;

  /// مثلاً «عمرانی»، «اشتغال»، «سلامت»
  final String category;
  final String dateLabel;
  final String timeAgo;
  final RequestStatus status;
  final String location;
  final List<Attachment> attachments;
  final List<TimelineEvent> timeline;
  final List<ResponseEntry> responses;
  final List<NoteEntry> notes;

  /// نهاد ارجاع‌شده (مثلاً «شهرداری بیرجند»)
  final String referredTo;

  CitizenRequest copyWith({
    String? id,
    Citizen? citizen,
    String? title,
    String? description,
    String? category,
    String? dateLabel,
    String? timeAgo,
    RequestStatus? status,
    String? location,
    List<Attachment>? attachments,
    List<TimelineEvent>? timeline,
    List<ResponseEntry>? responses,
    List<NoteEntry>? notes,
    String? referredTo,
  }) {
    return CitizenRequest(
      id: id ?? this.id,
      citizen: citizen ?? this.citizen,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      dateLabel: dateLabel ?? this.dateLabel,
      timeAgo: timeAgo ?? this.timeAgo,
      status: status ?? this.status,
      location: location ?? this.location,
      attachments: attachments ?? this.attachments,
      timeline: timeline ?? this.timeline,
      responses: responses ?? this.responses,
      notes: notes ?? this.notes,
      referredTo: referredTo ?? this.referredTo,
    );
  }
}
