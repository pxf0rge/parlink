/// «آموزش مسئولان دفتر» — درس‌هایی که پارلینک یا خود نمایندگان می‌سازند.
library;

/// نوع رسانه پیوست‌شده به یک درس.
enum TrainingMediaType {
  image,
  video;

  String get label => switch (this) {
        TrainingMediaType.image => 'عکس',
        TrainingMediaType.video => 'ویدیو',
      };
}

/// یک فایل رسانه (عکس/ویدیو) پیوست‌شده به درس آموزشی.
///
/// - [path]: مسیر فایل محلی وقتی نماینده با image_picker انتخاب کرده باشد.
/// - [label]: برچسب/نام فایل برای نمایش (برای داده‌های نمایشی هم استفاده می‌شود).
class TrainingMedia {
  const TrainingMedia({
    required this.type,
    required this.label,
    this.path,
  });

  final TrainingMediaType type;
  final String label;
  final String? path;

  bool get isImage => type == TrainingMediaType.image;
}

/// یک درس آموزشی برای مسئول دفتر.
class OfficeTrainingModule {
  const OfficeTrainingModule({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.steps,
    required this.durationMin,
    this.authorLabel = 'تیم پارلینک',
    this.media = const [],
    this.completed = false,
    this.targetAudience = 'both',
  });

  final String id;
  final String title;
  final String category;
  final String summary;

  /// جامعه هدف آموزش: 'both', 'office_head', 'advisors'
  final String targetAudience;

  String get targetAudienceLabel => switch (targetAudience) {
        'office_head' => 'صرفاً مسئول دفتر',
        'advisors' => 'صرفاً مشاوران',
        _ => 'مشاوران و مسئول دفتر',
      };

  /// گام‌های آموزش — هر گام یک بند.
  final List<String> steps;
  final int durationMin;
  final String authorLabel;

  /// عکس‌ها و ویدیوهای پیوست‌شده به این درس.
  final List<TrainingMedia> media;

  /// آیا کاربر جاری این درس را تکمیل کرده است.
  final bool completed;

  bool get hasMedia => media.isNotEmpty;

  List<TrainingMedia> get images =>
      media.where((m) => m.type == TrainingMediaType.image).toList(growable: false);

  List<TrainingMedia> get videos =>
      media.where((m) => m.type == TrainingMediaType.video).toList(growable: false);

  String get durationLabel => '$durationMin دقیقه';

  OfficeTrainingModule copyWith({
    String? id,
    String? title,
    String? category,
    String? summary,
    List<String>? steps,
    int? durationMin,
    String? authorLabel,
    List<TrainingMedia>? media,
    bool? completed,
    String? targetAudience,
  }) {
    return OfficeTrainingModule(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      summary: summary ?? this.summary,
      steps: steps ?? this.steps,
      durationMin: durationMin ?? this.durationMin,
      authorLabel: authorLabel ?? this.authorLabel,
      media: media ?? this.media,
      completed: completed ?? this.completed,
      targetAudience: targetAudience ?? this.targetAudience,
    );
  }
}
