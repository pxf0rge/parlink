import 'package:parlink/features/representatives/domain/models/rich_body.dart';

class RepPost {
  const RepPost({
    required this.id,
    required this.repUserId,
    required this.body,
    this.authorUserId,
    this.scope = 'public',
    this.channel = 'feed',
    this.kind = 'text',
    this.topic,
    this.title,
    this.mediaLabel,
    this.mediaUrl,
    this.liveDurationMin,
    this.liveStatus,
    this.scheduledAt,
    this.activityCategory,
    this.activityStatus,
    this.timeline = const [],
    this.attachmentUrl,
    this.attachmentLabel,
    this.chapters = const [],
    this.likeCount = 0,
    this.commentCount = 0,
    this.viewCount = 0,
    this.isPinned = false,
    this.pinnedAt,
    this.likedByMe = false,
    this.savedByMe = false,
    this.remindedByMe = false,
    this.followupSubscribed = false,
    this.repFirstName,
    this.repLastName,
    this.createdAt,
  });

  final int id;
  final int repUserId;
  final int? authorUserId;
  final String scope;
  final String channel;
  final String kind;
  final String? topic;
  final String? title;
  final String body;
  final String? mediaLabel;
  final String? mediaUrl;
  final int? liveDurationMin;

  /// `live` | `ended` | `scheduled`
  final String? liveStatus;
  final String? scheduledAt;

  /// `meeting` | `followup` | `visit` | `other`
  final String? activityCategory;

  /// `in_progress` | `held` | `published` | `done`
  final String? activityStatus;
  final List<Map<String, dynamic>> timeline;
  final String? attachmentUrl;
  final String? attachmentLabel;
  final List<Map<String, dynamic>> chapters;
  final int likeCount;
  final int commentCount;
  final int viewCount;
  final bool isPinned;
  final String? pinnedAt;
  final bool likedByMe;
  final bool savedByMe;
  final bool remindedByMe;
  final bool followupSubscribed;
  final String? repFirstName;
  final String? repLastName;
  final String? createdAt;

  bool get isActivityOrReport => channel == 'activity' || channel == 'report';

  bool get isLivePost => kind == 'live';

  bool get isLiveNow => isLivePost && liveStatus == 'live';

  bool get isLiveScheduled => isLivePost && liveStatus == 'scheduled';

  bool get isLiveArchived => isLivePost && !isLiveNow && !isLiveScheduled;

  String get activityCategoryLabel {
    switch (activityCategory) {
      case 'meeting':
        return 'نشست';
      case 'followup':
        return 'پیگیری';
      case 'visit':
        return 'بازدید';
      default:
        return channel == 'report' ? 'گزارش' : 'فعالیت';
    }
  }

  String get activityStatusLabel {
    switch (activityStatus) {
      case 'in_progress':
        return 'در حال پیگیری';
      case 'held':
        return 'برگزار شد';
      case 'published':
        return 'گزارش منتشر شد';
      case 'done':
        return 'انجام شد';
      default:
        return '';
    }
  }

  String get repDisplayName {
    final parts = [
      repFirstName,
      repLastName,
    ].whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty);
    return parts.join(' ');
  }

  bool get isVideo => kind == 'video';

  String get preview {
    final clean = RichBodyCodec.plainPreview(body, max: 120);
    if (clean.isNotEmpty) return clean;
    final t = (title ?? '').trim();
    if (t.isNotEmpty) return t;
    return '';
  }

  String? get firstImageUrl =>
      RichBodyCodec.firstImageUrl(body) ?? attachmentUrl ?? mediaUrl;

  int get inlineImageCount => RichBodyCodec.imageCount(body);

  factory RepPost.fromJson(Map<String, dynamic> json) {
    return RepPost(
      id: _asInt(json['id']),
      repUserId: _asInt(json['repUserId'] ?? json['rep_user_id']),
      authorUserId:
          json['authorUserId'] != null || json['author_user_id'] != null
          ? _asInt(json['authorUserId'] ?? json['author_user_id'])
          : null,
      scope: (json['scope'] as String?) ?? 'public',
      channel: (json['channel'] as String?) ?? 'feed',
      kind: (json['kind'] as String?) ?? 'text',
      topic: json['topic'] as String?,
      title: json['title'] as String?,
      body: (json['body'] as String?) ?? '',
      mediaLabel: (json['mediaLabel'] ?? json['media_label']) as String?,
      mediaUrl: (json['mediaUrl'] ?? json['media_url']) as String?,
      liveDurationMin:
          json['liveDurationMin'] != null || json['live_duration_min'] != null
          ? _asInt(json['liveDurationMin'] ?? json['live_duration_min'])
          : null,
      liveStatus: (json['liveStatus'] ?? json['live_status']) as String?,
      scheduledAt: (json['scheduledAt'] ?? json['scheduled_at']) as String?,
      activityCategory:
          (json['activityCategory'] ?? json['activity_category']) as String?,
      activityStatus:
          (json['activityStatus'] ?? json['activity_status']) as String?,
      timeline: _asMapList(json['timeline']),
      attachmentUrl:
          (json['attachmentUrl'] ?? json['attachment_url']) as String?,
      attachmentLabel:
          (json['attachmentLabel'] ?? json['attachment_label']) as String?,
      chapters: _asMapList(json['chapters']),
      likeCount: _asInt(json['likeCount'] ?? json['like_count']),
      commentCount: _asInt(json['commentCount'] ?? json['comment_count']),
      viewCount: _asInt(json['viewCount'] ?? json['view_count']),
      isPinned:
          json['isPinned'] == true ||
          json['is_pinned'] == true ||
          json['is_pinned'] == 1,
      pinnedAt: (json['pinnedAt'] ?? json['pinned_at']) as String?,
      likedByMe:
          json['likedByMe'] == true ||
          json['liked_by_me'] == true ||
          json['liked_by_me'] == 1,
      savedByMe:
          json['savedByMe'] == true ||
          json['saved_by_me'] == true ||
          json['saved_by_me'] == 1,
      remindedByMe:
          json['remindedByMe'] == true ||
          json['reminded_by_me'] == true ||
          json['reminded_by_me'] == 1,
      followupSubscribed:
          json['followupSubscribed'] == true ||
          json['followup_subscribed'] == true ||
          json['followup_subscribed'] == 1,
      repFirstName: (json['repFirstName'] ?? json['first_name']) as String?,
      repLastName: (json['repLastName'] ?? json['last_name']) as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) as String?,
    );
  }

  RepPost copyWith({
    int? likeCount,
    int? commentCount,
    bool? likedByMe,
    bool? savedByMe,
    bool? isPinned,
    bool? remindedByMe,
    bool? followupSubscribed,
  }) {
    return RepPost(
      id: id,
      repUserId: repUserId,
      authorUserId: authorUserId,
      scope: scope,
      channel: channel,
      kind: kind,
      topic: topic,
      title: title,
      body: body,
      mediaLabel: mediaLabel,
      mediaUrl: mediaUrl,
      liveDurationMin: liveDurationMin,
      liveStatus: liveStatus,
      scheduledAt: scheduledAt,
      activityCategory: activityCategory,
      activityStatus: activityStatus,
      timeline: timeline,
      attachmentUrl: attachmentUrl,
      attachmentLabel: attachmentLabel,
      chapters: chapters,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      viewCount: viewCount,
      isPinned: isPinned ?? this.isPinned,
      pinnedAt: pinnedAt,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
      remindedByMe: remindedByMe ?? this.remindedByMe,
      followupSubscribed: followupSubscribed ?? this.followupSubscribed,
      repFirstName: repFirstName,
      repLastName: repLastName,
      createdAt: createdAt,
    );
  }

  static List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }
}

class RepPostComment {
  const RepPostComment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.body,
    this.likeCount = 0,
    this.likedByMe = false,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.createdAt,
  });

  final int id;
  final int postId;
  final int userId;
  final String body;
  final int likeCount;
  final bool likedByMe;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String? createdAt;

  String get displayName {
    final parts = [
      firstName,
      lastName,
    ].whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty);
    final n = parts.join(' ');
    return n.isEmpty ? 'کاربر' : n;
  }

  factory RepPostComment.fromJson(Map<String, dynamic> json) {
    return RepPostComment(
      id: RepPost._asInt(json['id']),
      postId: RepPost._asInt(json['postId'] ?? json['post_id']),
      userId: RepPost._asInt(json['userId'] ?? json['user_id']),
      body: (json['body'] as String?) ?? '',
      likeCount: RepPost._asInt(json['likeCount'] ?? json['like_count']),
      likedByMe:
          json['likedByMe'] == true ||
          json['liked_by_me'] == true ||
          json['liked_by_me'] == 1,
      firstName: (json['firstName'] ?? json['first_name']) as String?,
      lastName: (json['lastName'] ?? json['last_name']) as String?,
      avatarUrl: (json['avatarUrl'] ?? json['avatar_url']) as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) as String?,
    );
  }

  RepPostComment copyWith({int? likeCount, bool? likedByMe}) {
    return RepPostComment(
      id: id,
      postId: postId,
      userId: userId,
      body: body,
      likeCount: likeCount ?? this.likeCount,
      likedByMe: likedByMe ?? this.likedByMe,
      firstName: firstName,
      lastName: lastName,
      avatarUrl: avatarUrl,
      createdAt: createdAt,
    );
  }
}

class RepPostDetail {
  const RepPostDetail({required this.post, required this.comments});

  final RepPost post;
  final List<RepPostComment> comments;
}

class FavoritesResult {
  const FavoritesResult({required this.saved, required this.liked});

  final List<RepPost> saved;
  final List<RepPost> liked;
}

/// اسنپ‌شات صفحه عمومی نماینده از API.
class RepPageSnapshot {
  const RepPageSnapshot({
    this.publicIntro,
    this.bio,
    this.domain,
    this.officeHours,
    this.commissionLabel,
    this.interestTags = const [],
    this.coverUrl,
    this.followerCount = 0,
    this.isFollowing = false,
    this.posts = const [],
    this.videos = const [],
    this.lives = const [],
    this.activities = const [],
    this.reports = const [],
  });

  final String? publicIntro;
  final String? bio;
  final String? domain;
  final String? officeHours;
  final String? commissionLabel;
  final List<String> interestTags;
  final String? coverUrl;
  final int followerCount;
  final bool isFollowing;
  final List<RepPost> posts;
  final List<RepPost> videos;
  final List<RepPost> lives;
  final List<RepPost> activities;
  final List<RepPost> reports;
}
