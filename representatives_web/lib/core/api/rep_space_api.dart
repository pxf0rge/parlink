import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/api/rep_posts_api.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/models/rep_space.dart';

/// API فضای نمایندگان: فید همکاران + موضوعات پرتکرار.
abstract final class RepSpaceApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<RepExperience>> fetchExperiences({String? topic}) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final q = (topic != null && topic.trim().isNotEmpty)
          ? '?topic=${Uri.encodeQueryComponent(topic.trim())}'
          : '';
      final data = await c.get('/api/rep-space/colleagues$q');
      final list = data['posts'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => experienceFromPost(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<RepExperience?> shareExperience({
    required String topic,
    required String title,
    required String body,
  }) async {
    final post = await RepPostsApi.createPost(
      title: title,
      topic: topic,
      body: body,
      channel: 'feed',
      scope: 'colleagues',
    );
    if (post == null) return null;
    return experienceFromPost({
      'id': post.id,
      'title': post.title,
      'topic': post.topic,
      'body': post.body,
      'likeCount': post.likeCount,
      'likedByMe': false,
      'createdAt': post.createdAt,
      'repFirstName': '',
      'repLastName': 'من',
    });
  }

  static Future<bool?> toggleExperienceLike(int postId) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-posts/$postId/like', {});
      return data['liked'] == true;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<List<HotTopic>> fetchHotTopics() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/rep-space/hot-topics');
      final list = data['topics'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => hotTopicFromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<HotTopic?> createHotTopic({
    required String title,
    required String description,
    String domain = 'عمومی',
    int citizenInquiries = 0,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-space/hot-topics', {
        'title': title,
        'description': description,
        'domain': domain,
        'citizenInquiries': citizenInquiries,
      });
      final topic = data['topic'];
      if (topic is! Map) return null;
      return hotTopicFromJson(Map<String, dynamic>.from(topic));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<HotTopic?> confirmHotTopic(int topicId) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data =
          await c.post('/api/rep-space/hot-topics/$topicId/confirm', {});
      final topic = data['topic'];
      if (topic is! Map) return null;
      final mapped = hotTopicFromJson(Map<String, dynamic>.from(topic));
      return mapped.copyWith(confirmedByMe: true);
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<HotTopic?> setHotTopicStatus({
    required int topicId,
    required HotTopicStatus status,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final apiStatus = switch (status) {
        HotTopicStatus.open => 'open',
        HotTopicStatus.inReview => 'in_review',
        HotTopicStatus.escalated => 'escalated',
      };
      final data = await c.post(
        '/api/rep-space/hot-topics/$topicId/status',
        {'status': apiStatus},
      );
      final topic = data['topic'];
      if (topic is! Map) return null;
      return hotTopicFromJson(Map<String, dynamic>.from(topic));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static RepExperience experienceFromPost(Map<String, dynamic> j) {
    final id = j['id'] is num
        ? (j['id'] as num).toInt()
        : int.tryParse('${j['id']}') ?? 0;
    final first =
        (j['repFirstName'] ?? j['first_name'] ?? '').toString().trim();
    final last = (j['repLastName'] ?? j['last_name'] ?? '').toString().trim();
    final author = '$first $last'.trim();
    final title = (j['title'] ?? '').toString().trim();
    final body = (j['body'] ?? '').toString().trim();
    final created = DateTime.tryParse(
      (j['createdAt'] ?? j['created_at'] ?? '')
          .toString()
          .replaceFirst(' ', 'T'),
    );
    return RepExperience(
      id: 'exp-$id',
      authorName: author.isEmpty ? 'نماینده' : author,
      topic: (j['topic'] ?? 'عمومی').toString().trim().isEmpty
          ? 'عمومی'
          : (j['topic'] ?? 'عمومی').toString().trim(),
      title: title.isNotEmpty
          ? title
          : (body.length > 40 ? '${body.substring(0, 40)}…' : body),
      body: body,
      timeAgo: _timeAgo(created),
      likes: j['likeCount'] is num
          ? (j['likeCount'] as num).toInt()
          : (j['like_count'] is num ? (j['like_count'] as num).toInt() : 0),
      likedByMe: j['likedByMe'] == true || j['liked_by_me'] == true,
    );
  }

  static HotTopic hotTopicFromJson(Map<String, dynamic> j) {
    final id = j['id'] is num
        ? (j['id'] as num).toInt()
        : int.tryParse('${j['id']}') ?? 0;
    final statusRaw = (j['status'] ?? 'open').toString();
    final status = switch (statusRaw) {
      'in_review' => HotTopicStatus.inReview,
      'escalated' => HotTopicStatus.escalated,
      _ => HotTopicStatus.open,
    };
    final created = DateTime.tryParse(
      (j['createdAt'] ?? j['created_at'] ?? '')
          .toString()
          .replaceFirst(' ', 'T'),
    );
    return HotTopic(
      id: 'topic-$id',
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      domainLabel: (j['domain'] ?? j['domainLabel'] ?? 'عمومی').toString(),
      inquiryCount: j['citizenInquiries'] is num
          ? (j['citizenInquiries'] as num).toInt()
          : (j['citizen_inquiries'] is num
              ? (j['citizen_inquiries'] as num).toInt()
              : 0),
      confirmCount: j['confirmCount'] is num
          ? (j['confirmCount'] as num).toInt()
          : (j['confirm_count'] is num
              ? (j['confirm_count'] as num).toInt()
              : 0),
      status: status,
      raisedByName: (j['raisedByName'] ?? 'نماینده').toString(),
      raisedAtLabel: created != null
          ? JalaliDates.formatDate(created)
          : JalaliDates.nowLabel(),
      confirmedByMe: j['confirmedByMe'] == true,
    );
  }

  static String _timeAgo(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'چند لحظه پیش';
    if (diff.inHours < 24) return '${diff.inHours} ساعت پیش';
    if (diff.inDays < 30) return '${diff.inDays} روز پیش';
    return JalaliDates.formatDate(date);
  }
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  void close() => _http.close();

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _request('POST', path, body: body);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${RepSpaceApi._baseUrl}$path');
    final headers = {
      'Accept': 'application/json; charset=utf-8',
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
    };
    final response = method == 'POST'
        ? await _http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 12))
        : await _http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 10));
    if (response.statusCode >= 400) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw StateError('bad json');
    final map = Map<String, dynamic>.from(decoded);
    final nested = map['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return map;
  }
}
