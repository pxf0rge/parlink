import 'package:parlink_representatives_web/domain/enums.dart';

/// فعالیت ثبت‌شده توسط نماینده.
class Activity {
  const Activity({
    required this.id,
    required this.category,
    required this.title,
    required this.dateLabel,
    required this.description,
    this.location = '',
    this.timeLabel = '',
    this.imageKey = '',
    this.imageCount = 0,
  });

  final String id;
  final ActivityCategory category;
  final String title;
  final String dateLabel;
  final String description;
  final String location;
  final String timeLabel;

  /// کلید تصویر نمایشی ('majlis' یا '') — بدون هیچ وابستگی شبکه‌ای.
  final String imageKey;
  final int imageCount;
}
