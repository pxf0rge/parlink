/// مدل‌های «پیشنهادهای مردمی» با حمایت شهروندان.
class CommunitySupporter {
  const CommunitySupporter({
    required this.fullName,
    required this.city,
  });

  final String fullName;
  final String city;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '؟';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'city': city,
      };

  factory CommunitySupporter.fromJson(Map<String, dynamic> json) =>
      CommunitySupporter(
        fullName: (json['fullName'] ?? '').toString(),
        city: (json['city'] ?? '').toString(),
      );
}

class CommunityComment {
  const CommunityComment({
    required this.author,
    required this.text,
    required this.dateLabel,
  });

  final String author;
  final String text;
  final String dateLabel;

  Map<String, dynamic> toJson() => {
        'author': author,
        'text': text,
        'dateLabel': dateLabel,
      };

  factory CommunityComment.fromJson(Map<String, dynamic> json) =>
      CommunityComment(
        author: (json['author'] ?? '').toString(),
        text: (json['text'] ?? '').toString(),
        dateLabel: (json['dateLabel'] ?? '').toString(),
      );
}

class CommunitySuggestion {
  const CommunitySuggestion({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.authorName,
    required this.authorCity,
    required this.dateLabel,
    required this.timeAgo,
    required this.supportCount,
    required this.statusLabel,
    this.supportedByMe = false,
    this.supporters = const [],
    this.comments = const [],
    this.remoteId,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String authorName;
  final String authorCity;
  final String dateLabel;
  final String timeAgo;
  final int supportCount;
  final String statusLabel;
  final bool supportedByMe;
  final List<CommunitySupporter> supporters;
  final List<CommunityComment> comments;

  /// شناسه ردیف در سرور (وقتی پیشنهاد از بک‌اند آمده باشد) — برای ثبت حمایت.
  final int? remoteId;

  CommunitySuggestion copyWith({
    int? supportCount,
    bool? supportedByMe,
    List<CommunitySupporter>? supporters,
    List<CommunityComment>? comments,
  }) {
    return CommunitySuggestion(
      id: id,
      title: title,
      description: description,
      category: category,
      authorName: authorName,
      authorCity: authorCity,
      dateLabel: dateLabel,
      timeAgo: timeAgo,
      supportCount: supportCount ?? this.supportCount,
      statusLabel: statusLabel,
      supportedByMe: supportedByMe ?? this.supportedByMe,
      supporters: supporters ?? this.supporters,
      comments: comments ?? this.comments,
      remoteId: remoteId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'authorName': authorName,
        'authorCity': authorCity,
        'dateLabel': dateLabel,
        'timeAgo': timeAgo,
        'supportCount': supportCount,
        'statusLabel': statusLabel,
        'supportedByMe': supportedByMe,
        'supporters': supporters.map((s) => s.toJson()).toList(),
        'comments': comments.map((c) => c.toJson()).toList(),
        'remoteId': remoteId,
      };

  factory CommunitySuggestion.fromJson(Map<String, dynamic> json) =>
      CommunitySuggestion(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        category: (json['category'] ?? '').toString(),
        authorName: (json['authorName'] ?? '').toString(),
        authorCity: (json['authorCity'] ?? '').toString(),
        dateLabel: (json['dateLabel'] ?? '').toString(),
        timeAgo: (json['timeAgo'] ?? '').toString(),
        supportCount: (json['supportCount'] as num?)?.toInt() ?? 0,
        statusLabel: (json['statusLabel'] ?? '').toString(),
        supportedByMe: json['supportedByMe'] == true,
        supporters: ((json['supporters'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CommunitySupporter.fromJson)
            .toList(),
        comments: ((json['comments'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CommunityComment.fromJson)
            .toList(),
        remoteId: (json['remoteId'] as num?)?.toInt(),
      );
}
