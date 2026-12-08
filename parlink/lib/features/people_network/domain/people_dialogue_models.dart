import 'package:parlink/core/utils/persian_digits.dart';

class PeopleTopic {
  const PeopleTopic({
    required this.id,
    required this.slug,
    required this.title,
    this.iconKey = '',
  });

  final int id;
  final String slug;
  final String title;
  final String iconKey;

  factory PeopleTopic.fromJson(Map<String, dynamic> json) => PeopleTopic(
        id: (json['id'] as num?)?.toInt() ?? 0,
        slug: json['slug'] as String? ?? '',
        title: json['title'] as String? ?? '',
        iconKey: json['iconKey'] as String? ?? '',
      );
}

class PeopleAuthor {
  const PeopleAuthor({
    required this.id,
    required this.fullName,
    this.avatarUrl,
    this.role = 'citizen',
  });

  final int id;
  final String fullName;
  final String? avatarUrl;
  final String role;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    String firstRune(String s) => String.fromCharCodes(s.runes.take(1));
    if (parts.length == 1) return firstRune(parts.first);
    return '${firstRune(parts.first)}${firstRune(parts.last)}';
  }

  factory PeopleAuthor.fromJson(Map<String, dynamic> json) => PeopleAuthor(
        id: (json['id'] as num?)?.toInt() ?? 0,
        fullName: (json['fullName'] as String?)?.trim().isNotEmpty == true
            ? (json['fullName'] as String).trim()
            : 'کاربر',
        avatarUrl: json['avatarUrl'] as String?,
        role: json['role'] as String? ?? 'citizen',
      );
}

class PeoplePollOption {
  const PeoplePollOption({
    required this.id,
    required this.label,
    required this.votes,
  });

  final int id;
  final String label;
  final int votes;

  factory PeoplePollOption.fromJson(Map<String, dynamic> json) =>
      PeoplePollOption(
        id: (json['id'] as num?)?.toInt() ?? 0,
        label: json['label'] as String? ?? '',
        votes: (json['votes'] as num?)?.toInt() ?? 0,
      );
}

class PeoplePoll {
  const PeoplePoll({
    required this.id,
    required this.question,
    required this.options,
    required this.totalVotes,
    this.myOptionId,
  });

  final int id;
  final String question;
  final List<PeoplePollOption> options;
  final int totalVotes;
  final int? myOptionId;

  factory PeoplePoll.fromJson(Map<String, dynamic> json) {
    final opts = (json['options'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(PeoplePollOption.fromJson)
        .toList();
    return PeoplePoll(
      id: (json['id'] as num?)?.toInt() ?? 0,
      question: json['question'] as String? ?? '',
      options: opts,
      totalVotes: (json['totalVotes'] as num?)?.toInt() ?? 0,
      myOptionId: (json['myOptionId'] as num?)?.toInt(),
    );
  }
}

enum PeoplePostStatus {
  draft,
  published,
  needsEdit,
  pendingReview,
  hidden;

  static PeoplePostStatus fromApi(String raw) => switch (raw) {
        'draft' => PeoplePostStatus.draft,
        'needs_edit' => PeoplePostStatus.needsEdit,
        'pending_review' => PeoplePostStatus.pendingReview,
        'hidden' => PeoplePostStatus.hidden,
        _ => PeoplePostStatus.published,
      };

  String get apiValue => switch (this) {
        PeoplePostStatus.draft => 'draft',
        PeoplePostStatus.needsEdit => 'needs_edit',
        PeoplePostStatus.pendingReview => 'pending_review',
        PeoplePostStatus.hidden => 'hidden',
        PeoplePostStatus.published => 'published',
      };

  String get label => switch (this) {
        PeoplePostStatus.draft => 'پیش‌نویس',
        PeoplePostStatus.published => 'منتشر شده',
        PeoplePostStatus.needsEdit => 'نیاز به ویرایش',
        PeoplePostStatus.pendingReview => 'در انتظار بازبینی',
        PeoplePostStatus.hidden => 'مخفی',
      };
}

class PeoplePost {
  const PeoplePost({
    required this.id,
    required this.title,
    required this.body,
    required this.status,
    required this.author,
    this.districtLabel = '',
    this.scope = 'parliament',
    this.cityId,
    this.councilId,
    this.topic,
    this.imageUrl,
    this.linkedSuggestionId,
    this.linkedLawId,
    this.linkedResolutionId,
    this.linkedResolutionTitle,
    this.linkedCouncilSuggestionId,
    this.linkedCouncilSuggestionTitle,
    this.poll,
    this.replyCount = 0,
    this.saveCount = 0,
    this.savedByMe = false,
    this.reviewReason,
    this.reviewerNote,
    this.publishedAt,
    this.createdAt,
    this.isMine = false,
  });

  final int id;
  final String title;
  final String body;
  final PeoplePostStatus status;
  final PeopleAuthor author;
  final String districtLabel;
  final String scope;
  final int? cityId;
  final int? councilId;
  final PeopleTopic? topic;
  final String? imageUrl;
  final int? linkedSuggestionId;
  final int? linkedLawId;
  final int? linkedResolutionId;
  final String? linkedResolutionTitle;
  final int? linkedCouncilSuggestionId;
  final String? linkedCouncilSuggestionTitle;
  final PeoplePoll? poll;
  final int replyCount;
  final int saveCount;
  final bool savedByMe;
  final String? reviewReason;
  final String? reviewerNote;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final bool isMine;

  String get timeLabel {
    final date = publishedAt ?? createdAt;
    if (date == null) return '';
    return peopleDialogueTimeAgo(date);
  }

  String get preview {
    final text = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 140) return text;
    return '${text.substring(0, 139)}…';
  }

  factory PeoplePost.fromJson(Map<String, dynamic> json) {
    final topicJson = json['topic'];
    return PeoplePost(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      status: PeoplePostStatus.fromApi(json['status'] as String? ?? 'published'),
      author: PeopleAuthor.fromJson(
        json['author'] as Map<String, dynamic>? ?? const {},
      ),
      districtLabel: json['districtLabel'] as String? ?? '',
      scope: json['scope'] as String? ?? 'parliament',
      cityId: (json['cityId'] as num?)?.toInt(),
      councilId: (json['councilId'] as num?)?.toInt(),
      topic: topicJson is Map<String, dynamic>
          ? PeopleTopic.fromJson(topicJson)
          : null,
      imageUrl: json['imageUrl'] as String?,
      linkedSuggestionId: (json['linkedSuggestionId'] as num?)?.toInt(),
      linkedLawId: (json['linkedLawId'] as num?)?.toInt(),
      linkedResolutionId: (json['linkedResolutionId'] as num?)?.toInt(),
      linkedResolutionTitle: json['linkedResolutionTitle'] as String?,
      linkedCouncilSuggestionId: (json['linkedCouncilSuggestionId'] as num?)?.toInt(),
      linkedCouncilSuggestionTitle: json['linkedCouncilSuggestionTitle'] as String?,
      poll: json['poll'] is Map<String, dynamic>
          ? PeoplePoll.fromJson(json['poll'] as Map<String, dynamic>)
          : null,
      replyCount: (json['replyCount'] as num?)?.toInt() ?? 0,
      saveCount: (json['saveCount'] as num?)?.toInt() ?? 0,
      savedByMe: json['savedByMe'] as bool? ?? false,
      reviewReason: json['reviewReason'] as String?,
      reviewerNote: json['reviewerNote'] as String?,
      publishedAt: _parseDate(json['publishedAt']),
      createdAt: _parseDate(json['createdAt']),
      isMine: json['isMine'] as bool? ?? false,
    );
  }
}

class PeopleReply {
  const PeopleReply({
    required this.id,
    required this.body,
    required this.author,
    this.parentReplyId,
    this.isOffice = false,
    this.officeTitle,
    this.createdAt,
    this.children = const [],
  });

  final int id;
  final String body;
  final PeopleAuthor author;
  final int? parentReplyId;
  final bool isOffice;
  final String? officeTitle;
  final DateTime? createdAt;
  final List<PeopleReply> children;

  factory PeopleReply.fromJson(Map<String, dynamic> json) {
    final kids = (json['children'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(PeopleReply.fromJson)
        .toList();
    return PeopleReply(
      id: (json['id'] as num?)?.toInt() ?? 0,
      body: json['body'] as String? ?? '',
      author: PeopleAuthor.fromJson(
        json['author'] as Map<String, dynamic>? ?? const {},
      ),
      parentReplyId: (json['parentReplyId'] as num?)?.toInt(),
      isOffice: json['isOffice'] as bool? ?? false,
      officeTitle: json['officeTitle'] as String?,
      createdAt: _parseDate(json['createdAt']),
      children: kids,
    );
  }
}

class PeopleMyReplyItem {
  const PeopleMyReplyItem({
    required this.id,
    required this.body,
    required this.postId,
    required this.postTitle,
    this.createdAt,
  });

  final int id;
  final String body;
  final int postId;
  final String postTitle;
  final DateTime? createdAt;

  factory PeopleMyReplyItem.fromJson(Map<String, dynamic> json) =>
      PeopleMyReplyItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        body: json['body'] as String? ?? '',
        postId: (json['postId'] as num?)?.toInt() ?? 0,
        postTitle: json['postTitle'] as String? ?? '',
        createdAt: _parseDate(json['createdAt']),
      );
}

DateTime? _parseDate(dynamic raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(raw.replaceFirst(' ', 'T'));
}

String peopleDialogueTimeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 60) return 'چند لحظه پیش';
  if (diff.inHours < 24) {
    return '${toPersianDigits('${diff.inHours}')} ساعت پیش';
  }
  if (diff.inDays < 30) {
    return '${toPersianDigits('${diff.inDays}')} روز پیش';
  }
  if (diff.inDays < 365) {
    return '${toPersianDigits('${diff.inDays ~/ 30}')} ماه پیش';
  }
  return '${toPersianDigits('${diff.inDays ~/ 365}')} سال پیش';
}
