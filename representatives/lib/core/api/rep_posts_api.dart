import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';

/// API مدیریت مطالب صفحه عمومی نماینده (و مسئول دفتر).
abstract final class RepPostsApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_AuthClient?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _AuthClient(token);
  }

  /// صفحهٔ خودم / نمایندهٔ پیوندشده (برای office_chief).
  static Future<RepSpacePageData?> fetchMyPage() async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.get('/api/rep-space/page');
      final page = data['page'] as Map<String, dynamic>? ?? {};
      final List<RepApiPost> posts = [];
      final List<RepApiPost> videos = [];

      void take(dynamic raw, {required bool forceVideo}) {
        if (raw is! List) return;
        for (final e in raw.whereType<Map>()) {
          final p = RepApiPost.fromJson(Map<String, dynamic>.from(e));
          if (forceVideo || p.isVideo) {
            videos.add(p);
          } else {
            posts.add(p);
          }
        }
      }

      // ترجیح: از page (جداسازی سرور)
      if (page['posts'] is List || page['videos'] is List) {
        take(page['posts'], forceVideo: false);
        take(page['videos'], forceVideo: true);
      } else {
        take(data['posts'], forceVideo: false);
      }

      return RepSpacePageData(
        followerCount: _asInt(page['followerCount'] ?? page['follower_count']),
        posts: posts,
        videos: videos,
        repUserId: _asInt(page['repUserId'] ?? page['rep_user_id']),
      );
    } on RepPostsApiException {
      rethrow;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// فهرست فعالیت‌ها و گزارش‌های ثبت‌شده روی صفحهٔ نماینده.
  static Future<List<RepApiPost>> fetchMyActivityReports() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final pageData = await c.get('/api/rep-space/page');
      final page = pageData['page'] as Map<String, dynamic>? ?? {};
      var ownerId = _asInt(page['repUserId'] ?? page['rep_user_id']);
      if (ownerId <= 0) {
        // fallback: از پست‌ها
        final posts = pageData['posts'];
        if (posts is List && posts.isNotEmpty && posts.first is Map) {
          ownerId = _asInt(
            (posts.first as Map)['repUserId'] ??
                (posts.first as Map)['rep_user_id'],
          );
        }
      }
      if (ownerId <= 0) {
        // فعالیت‌ها ممکن است داخل page باشند
        return _parseActivityLists(page);
      }

      final data = await c.get('/api/rep-pages/$ownerId/activity-reports');
      final fromEndpoint = _parseActivityLists(data);
      if (fromEndpoint.isNotEmpty) return fromEndpoint;
      return _parseActivityLists(page);
    } on RepPostsApiException {
      rethrow;
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static List<RepApiPost> _parseActivityLists(Map<String, dynamic> data) {
    final out = <RepApiPost>[];
    void take(dynamic raw) {
      if (raw is! List) return;
      for (final e in raw.whereType<Map>()) {
        out.add(RepApiPost.fromJson(Map<String, dynamic>.from(e)));
      }
    }

    take(data['activities']);
    take(data['reports']);
    out.sort((a, b) {
      final aa = a.createdAt ?? '';
      final bb = b.createdAt ?? '';
      return bb.compareTo(aa);
    });
    return out;
  }

  static Future<RepApiPost?> createPost({
    required String body,
    String? title,
    String? topic,
    String channel = 'feed',
    String scope = 'public',
    String? activityCategory,
    String? activityStatus,
    List<Map<String, dynamic>>? timeline,
    String? attachmentUrl,
    String? attachmentLabel,
    String? liveStatus,
    String? scheduledAt,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final payload = <String, dynamic>{
        'body': body,
        'scope': scope == 'colleagues' ? 'colleagues' : 'public',
        'kind': liveStatus != null ? 'live' : 'text',
        'channel': channel,
      };
      if (title != null && title.trim().isNotEmpty) {
        payload['title'] = title.trim();
      }
      if (topic != null && topic.trim().isNotEmpty) {
        payload['topic'] = topic.trim();
      }
      if (activityCategory != null && activityCategory.isNotEmpty) {
        payload['activityCategory'] = activityCategory;
      }
      if (activityStatus != null && activityStatus.isNotEmpty) {
        payload['activityStatus'] = activityStatus;
      }
      if (timeline != null && timeline.isNotEmpty) {
        payload['timeline'] = timeline;
      }
      if (attachmentUrl != null && attachmentUrl.trim().isNotEmpty) {
        payload['attachmentUrl'] = attachmentUrl.trim();
      }
      if (attachmentLabel != null && attachmentLabel.trim().isNotEmpty) {
        payload['attachmentLabel'] = attachmentLabel.trim();
      }
      if (liveStatus != null) payload['liveStatus'] = liveStatus;
      if (scheduledAt != null && scheduledAt.trim().isNotEmpty) {
        payload['scheduledAt'] = scheduledAt.trim();
      }
      final data = await c.post('/api/rep-space/posts', payload);
      final post = data['post'];
      if (post is! Map) return null;
      return RepApiPost.fromJson(Map<String, dynamic>.from(post));
    } on RepPostsApiException {
      rethrow;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// آپلود تصویر برای قرار دادن داخل متن گزارش/فعالیت.
  static Future<({String url, String? mediaLabel})?> uploadInlineImage(
    File imageFile,
  ) async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/api/rep-space/media');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json; charset=utf-8';
    final filename = imageFile.path.split(RegExp(r'[\\/]')).last;
    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: filename,
      ),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic> decoded = {};
    try {
      final d = jsonDecode(response.body);
      if (d is Map<String, dynamic>) decoded = d;
    } catch (_) {}

    if (response.statusCode >= 400 || decoded['success'] == false) {
      final err = decoded['error'];
      final msg = err is Map
          ? (err['message'] ?? err['code'] ?? 'آپلود تصویر ناموفق بود.')
                .toString()
          : (decoded['message'] ?? 'آپلود تصویر ناموفق بود.').toString();
      throw RepPostsApiException(
        msg,
        code: err is Map ? err['code']?.toString() : null,
      );
    }

    final data = decoded['data'] is Map
        ? Map<String, dynamic>.from(decoded['data'] as Map)
        : decoded;
    final url = (data['url'] as String?)?.trim() ?? '';
    if (url.isEmpty) return null;
    return (
      url: url,
      mediaLabel: (data['mediaLabel'] ?? data['media_label']) as String?,
    );
  }

  /// انتشار ویدیو با کپشن — ذخیره مستقیم روی سرور.
  static Future<RepApiPost?> createVideoPost({
    required File videoFile,
    required String caption,
    String? title,
  }) async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/api/rep-space/posts');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json; charset=utf-8';
    request.fields['kind'] = 'video';
    request.fields['scope'] = 'public';
    request.fields['body'] = caption;
    if (title != null && title.trim().isNotEmpty) {
      request.fields['title'] = title.trim();
    }
    final filename = videoFile.path.split(RegExp(r'[\\/]')).last;
    request.files.add(
      await http.MultipartFile.fromPath(
        'video',
        videoFile.path,
        filename: filename,
      ),
    );

    final streamed = await request.send().timeout(const Duration(minutes: 3));
    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic> decoded = {};
    try {
      final d = jsonDecode(response.body);
      if (d is Map<String, dynamic>) decoded = d;
    } catch (_) {}

    if (response.statusCode >= 400 || decoded['success'] == false) {
      final msg =
          (decoded['message'] ?? decoded['code'] ?? 'آپلود ویدیو ناموفق بود.')
              .toString();
      throw RepPostsApiException(msg, code: decoded['code']?.toString());
    }

    final post = decoded['post'];
    if (post is! Map) return null;
    return RepApiPost.fromJson(Map<String, dynamic>.from(post));
  }

  static Future<bool> deletePost(int postId) async {
    final c = await _client();
    if (c == null) return false;
    try {
      await c.delete('/api/rep-space/posts/$postId');
      return true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }

  static Future<RepApiPost?> pinPost(int postId, {bool pinned = true}) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-posts/$postId/pin', {
        'pinned': pinned,
      });
      final post = data['post'];
      if (post is! Map) return null;
      return RepApiPost.fromJson(Map<String, dynamic>.from(post));
    } on RepPostsApiException {
      rethrow;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// دریافت نظرات / کامنت‌های یک مطلب
  static Future<List<RepPostComment>> fetchComments(int postId) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/rep-posts/$postId');
      final rawList = data['comments'] as List<dynamic>? ?? const [];
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(RepPostComment.fromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  /// ثبت پاسخ یا نظر توسط نماینده / دفتر
  static Future<RepPostComment?> addComment(int postId, String body) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final res =
          await c.post('/api/rep-posts/$postId/comments', {'body': body});
      return RepPostComment.fromJson(res);
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// حذف نظر توسط نماینده
  static Future<bool> deleteComment(int commentId) async {
    final c = await _client();
    if (c == null) return false;
    try {
      await c.delete('/api/rep-space/comments/$commentId');
      return true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }

  /// ویرایش مطلب توسط نماینده
  static Future<RepApiPost?> updatePost(
    int postId, {
    String? title,
    required String body,
    String? topic,
    String? activityStatus,
    List<Map<String, dynamic>>? timeline,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final payload = <String, dynamic>{
        'body': body,
      };
      if (title != null) payload['title'] = title;
      if (topic != null) payload['topic'] = topic;
      if (activityStatus != null) payload['activityStatus'] = activityStatus;
      if (timeline != null) payload['timeline'] = timeline;
      final data = await c.put('/api/rep-space/posts/$postId', payload);
      final post = data['post'];
      if (post is! Map) return null;
      return RepApiPost.fromJson(Map<String, dynamic>.from(post));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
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
    this.authorName = 'کاربر',
    this.avatarUrl,
    this.createdAt,
  });

  final int id;
  final int postId;
  final int userId;
  final String body;
  final int likeCount;
  final bool likedByMe;
  final String authorName;
  final String? avatarUrl;
  final String? createdAt;

  factory RepPostComment.fromJson(Map<String, dynamic> json) {
    final first = (json['firstName'] ?? json['first_name'] ?? '').toString();
    final last = (json['lastName'] ?? json['last_name'] ?? '').toString();
    final full = '$first $last'.trim();
    return RepPostComment(
      id: RepPostsApi._asInt(json['id']),
      postId: RepPostsApi._asInt(json['postId'] ?? json['post_id']),
      userId: RepPostsApi._asInt(json['userId'] ?? json['user_id']),
      body: (json['body'] ?? '').toString(),
      likeCount: RepPostsApi._asInt(json['likeCount'] ?? json['like_count']),
      likedByMe: json['likedByMe'] == true || json['liked_by_me'] == 1,
      authorName: full.isNotEmpty ? full : 'شهروند',
      avatarUrl: json['avatarUrl']?.toString() ?? json['avatar_url']?.toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
    );
  }
}

class RepSpacePageData {
  const RepSpacePageData({
    required this.followerCount,
    required this.posts,
    this.videos = const [],
    this.repUserId = 0,
  });

  final int followerCount;
  final List<RepApiPost> posts;
  final List<RepApiPost> videos;
  final int repUserId;
}

class RepApiPost {
  const RepApiPost({
    required this.id,
    required this.body,
    this.title,
    this.topic,
    this.kind = 'text',
    this.channel = 'feed',
    this.mediaLabel,
    this.mediaUrl,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isPinned = false,
    this.createdAt,
    this.activityStatus,
    this.timeline = const [],
  });

  final int id;
  final String? title;
  final String? topic;
  final String body;
  final String kind;
  final String channel;
  final String? mediaLabel;
  final String? mediaUrl;
  final int likeCount;
  final int commentCount;
  final bool isPinned;
  final String? createdAt;
  final String? activityStatus;
  final List<Map<String, dynamic>> timeline;

  bool get isVideo => kind == 'video';
  bool get isActivityOrReport => channel == 'activity' || channel == 'report';

  factory RepApiPost.fromJson(Map<String, dynamic> json) {
    final rawTimeline = json['timeline'];
    final parsedTimeline = rawTimeline is List
        ? rawTimeline
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    return RepApiPost(
      id: RepPostsApi._asInt(json['id']),
      title: json['title'] as String?,
      topic: json['topic'] as String?,
      body: (json['body'] as String?) ?? '',
      kind: (json['kind'] as String?) ?? 'text',
      channel: (json['channel'] as String?) ?? 'feed',
      mediaLabel: (json['mediaLabel'] ?? json['media_label']) as String?,
      mediaUrl: (json['mediaUrl'] ?? json['media_url']) as String?,
      likeCount: RepPostsApi._asInt(json['likeCount'] ?? json['like_count']),
      commentCount: RepPostsApi._asInt(
        json['commentCount'] ?? json['comment_count'],
      ),
      isPinned:
          json['isPinned'] == true ||
          json['is_pinned'] == true ||
          json['is_pinned'] == 1,
      createdAt: (json['createdAt'] ?? json['created_at']) as String?,
      activityStatus: (json['activityStatus'] ?? json['activity_status']) as String?,
      timeline: parsedTimeline,
    );
  }
}

class RepPostsApiException implements Exception {
  RepPostsApiException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => message;
}

class _AuthClient {
  _AuthClient(this.token)
    : _http = HttpClient()..connectionTimeout = const Duration(seconds: 8);

  final String token;
  final HttpClient _http;

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _request('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${RepPostsApi._baseUrl}$path');
    final request = switch (method) {
      'POST' => await _http.postUrl(uri).timeout(const Duration(seconds: 8)),
      'PUT' => await _http.putUrl(uri).timeout(const Duration(seconds: 8)),
      'DELETE' =>
          await _http.deleteUrl(uri).timeout(const Duration(seconds: 8)),
      _ => await _http.getUrl(uri).timeout(const Duration(seconds: 8)),
    };
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json; charset=utf-8',
    );
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close().timeout(const Duration(seconds: 15));
    final raw = await response.transform(utf8.decoder).join();
    Map<String, dynamic> decoded = {};
    try {
      final d = jsonDecode(raw);
      if (d is Map<String, dynamic>) decoded = d;
    } catch (_) {}
    if (response.statusCode >= 400) {
      final err = decoded['error'];
      final msg = err is Map
          ? (err['message'] ?? err['code'] ?? 'خطا').toString()
          : 'خطای سرور (${response.statusCode})';
      final code = err is Map ? err['code']?.toString() : null;
      throw RepPostsApiException(msg, code: code);
    }
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    return decoded;
  }

  void close() => _http.close(force: true);
}
