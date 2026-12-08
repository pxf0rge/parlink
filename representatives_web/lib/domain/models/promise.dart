import 'package:parlink_representatives_web/domain/enums.dart';

class ProgressUpdate {
  const ProgressUpdate({
    required this.title,
    required this.description,
    required this.dateLabel,
    required this.progressAfter,
  });

  final String title;
  final String description;
  final String dateLabel;
  final int progressAfter;
}

/// وعده/تعهد انتخاباتی نماینده.
class Promise {
  const Promise({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.madeDateLabel,
    required this.dueDateLabel,
    required this.progress,
    required this.status,
    this.updates = const [],
    this.related = const [],
  });

  final String id;
  final String title;
  final String description;

  /// مثلاً «عمرانی»، «اشتغال»، «آب و فاضلاب»
  final String category;
  final String madeDateLabel;
  final String dueDateLabel;
  final int progress;
  final PromiseStatus status;
  final List<ProgressUpdate> updates;

  /// عنوان فعالیت‌های مرتبط
  final List<String> related;

  Promise copyWith({
    String? title,
    int? progress,
    PromiseStatus? status,
    List<ProgressUpdate>? updates,
    List<String>? related,
  }) {
    return Promise(
      id: id,
      title: title ?? this.title,
      description: description,
      category: category,
      madeDateLabel: madeDateLabel,
      dueDateLabel: dueDateLabel,
      progress: progress ?? this.progress,
      status: status ?? this.status,
      updates: updates ?? this.updates,
      related: related ?? this.related,
    );
  }
}
