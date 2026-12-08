/// مدل اعلان درون‌برنامه‌ای شهروند.
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.read,
    this.refKind = '',
    this.refId = '',
    this.createdAt = '',
  });

  final String id;
  final String category;
  final String title;
  final String body;
  final String timeLabel;
  final bool read;
  final String refKind;
  final String refId;
  final String createdAt;

  factory AppNotificationItem.fromJson(Map<String, dynamic> j) {
    return AppNotificationItem(
      id: (j['id'] ?? '').toString(),
      category: (j['category'] ?? 'system').toString(),
      title: (j['title'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      timeLabel: (j['timeLabel'] ?? j['createdAt'] ?? '').toString(),
      read: j['read'] == true,
      refKind: (j['refKind'] ?? '').toString(),
      refId: (j['refId'] ?? '').toString(),
      createdAt: (j['createdAt'] ?? '').toString(),
    );
  }

  AppNotificationItem copyWith({bool? read}) {
    return AppNotificationItem(
      id: id,
      category: category,
      title: title,
      body: body,
      timeLabel: timeLabel,
      read: read ?? this.read,
      refKind: refKind,
      refId: refId,
      createdAt: createdAt,
    );
  }

  String get categoryLabel => switch (category) {
        'citizens' => 'پیگیری‌ها',
        'messages' => 'پیام‌ها',
        'activities' => 'فعالیت‌ها',
        'sessions' => 'جلسات',
        _ => 'سیستم',
      };
}
