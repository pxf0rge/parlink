import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/domain/models/rep_vote_stance.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';

class RepresentativesRepository {
  RepresentativesRepository({ApiClient? apiClient})
    : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<RepresentativeListResult> fetchRepresentatives({
    int page = 1,
    int perPage = 24,
    String? query,
    String? province,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'perPage': '$perPage',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (province != null && province.trim().isNotEmpty)
        'province': province.trim(),
    };
    final queryString = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    final data = await _api.get('/api/representatives?$queryString');
    return RepresentativeListResult.fromJson(data);
  }

  /// نمایندگانی که در پارلینک اکانت فعال دارند (برای «نماینده ام»).
  Future<RepresentativeListResult> fetchParlinkRepresentatives({
    int page = 1,
    int perPage = 100,
    String? query,
    String? province,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'perPage': '$perPage',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (province != null && province.trim().isNotEmpty)
        'province': province.trim(),
    };
    final queryString = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    final data = await _api.get('/api/representatives/on-parlink?$queryString');
    return RepresentativeListResult.fromJson(data);
  }

  Future<Representative> fetchRepresentative(int id) async {
    final data = await _api.get('/api/representatives/$id');
    return Representative.fromJson(
      data['representative'] as Map<String, dynamic>? ?? {},
    );
  }

  /// فالو / آنفالو صفحه نماینده — برمی‌گرداند وضعیت جدید `following`.
  Future<bool> toggleFollow(int repUserId) async {
    final data = await _api.post('/api/rep-pages/$repUserId/follow');
    return data['following'] == true;
  }

  /// صفحه عمومی نماینده — معرفی، حوزه تخصصی، آمار و مطالب/ویدیو.
  Future<RepPageSnapshot> fetchRepPage(int repUserId) async {
    return _fetchRepPage(repUserId);
  }

  /// مطالب صفحه عمومی نماینده (بدون لایو و ویدیو).
  Future<List<RepPost>> fetchRepPosts(int repUserId) async {
    final page = await _fetchRepPage(repUserId);
    return page.posts;
  }

  /// ویدیوها و لایوهای صفحه عمومی نماینده.
  Future<({List<RepPost> videos, List<RepPost> lives})> fetchRepVideosAndLives(
    int repUserId,
  ) async {
    final page = await _fetchRepPage(repUserId);
    return (videos: page.videos, lives: page.lives);
  }

  /// ویدیوهای صفحه عمومی نماینده.
  Future<List<RepPost>> fetchRepVideos(int repUserId) async {
    final page = await _fetchRepPage(repUserId);
    return page.videos;
  }

  /// گزارش‌ها و فعالیت‌های نماینده.
  Future<({List<RepPost> activities, List<RepPost> reports})>
  fetchActivityReports(int repUserId) async {
    final data = await _api.get('/api/rep-pages/$repUserId/activity-reports');
    List<RepPost> parse(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => RepPost.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return (
      activities: parse(data['activities']),
      reports: parse(data['reports']),
    );
  }

  Future<RepPageSnapshot> _fetchRepPage(int repUserId) async {
    final data = await _api.get('/api/rep-pages/$repUserId');
    final page = data['page'] as Map<String, dynamic>? ?? {};
    List<RepPost> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => RepPost.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final List<RepPost> posts;
    final List<RepPost> videos;
    final videosRaw = page['videos'];
    if (videosRaw is List) {
      posts = parseList(page['posts']).where((p) => !p.isVideo).toList();
      videos = parseList(videosRaw);
    } else {
      final all = parseList(page['posts']);
      posts = all.where((p) => !p.isVideo).toList();
      videos = all.where((p) => p.isVideo).toList();
    }

    return RepPageSnapshot(
      publicIntro: (page['publicIntro'] ?? page['public_intro']) as String?,
      bio: page['bio'] as String?,
      domain: (page['domain'] as String?)?.trim(),
      officeHours: (page['officeHours'] ?? page['office_hours']) as String?,
      commissionLabel:
          (page['commissionLabel'] ?? page['commission_label']) as String?,
      interestTags: _asStringList(
        page['interestTags'] ?? page['interest_tags'],
      ),
      coverUrl: (page['coverUrl'] ?? page['cover_url']) as String?,
      followerCount: _asInt(page['followerCount'] ?? page['follower_count']),
      isFollowing: page['isFollowing'] == true || page['is_following'] == true,
      posts: posts,
      videos: videos,
      lives: parseList(
        page['lives'] ?? page['savedLives'] ?? page['saved_lives'],
      ),
      activities: parseList(page['activities']),
      reports: parseList(page['reports']),
    );
  }

  static List<String> _asStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
  }

  Future<List<RepVoteStance>> fetchVotesStances(
    int repUserId, {
    String? type,
    String? query,
  }) async {
    final params = <String, String>{
      if (type != null && type.trim().isNotEmpty && type != 'all')
        'type': type.trim(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final qs = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    final path =
        '/api/rep-pages/$repUserId/votes-stances${qs.isEmpty ? '' : '?$qs'}';
    final data = await _api.get(path);
    final items = data['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((e) => RepVoteStance.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<bool> toggleLiveReminder(int postId) async {
    final data = await _api.post('/api/rep-posts/$postId/remind');
    return data['reminded'] == true;
  }

  Future<bool> toggleFollowupSubscribe(int postId) async {
    final data = await _api.post('/api/rep-posts/$postId/followup-subscribe');
    return data['subscribed'] == true;
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  Future<RepPostDetail> fetchPostDetail(int postId) async {
    final data = await _api.get('/api/rep-posts/$postId');
    final postJson = data['post'] as Map<String, dynamic>? ?? {};
    final commentsRaw = data['comments'];
    final comments = commentsRaw is List
        ? commentsRaw
              .whereType<Map>()
              .map((e) => RepPostComment.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <RepPostComment>[];
    return RepPostDetail(post: RepPost.fromJson(postJson), comments: comments);
  }

  Future<bool> togglePostLike(int postId) async {
    final data = await _api.post('/api/rep-posts/$postId/like');
    return data['liked'] == true;
  }

  Future<bool> togglePostSave(int postId) async {
    final data = await _api.post('/api/rep-posts/$postId/save');
    return data['saved'] == true;
  }

  Future<RepPostComment> addComment(int postId, String body) async {
    final data = await _api.post(
      '/api/rep-posts/$postId/comments',
      body: {'body': body},
    );
    return RepPostComment.fromJson(
      data['comment'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<bool> toggleCommentLike(int commentId) async {
    final data = await _api.post('/api/rep-posts/comments/$commentId/like');
    return data['liked'] == true;
  }

  Future<bool> reportComment(int commentId, {String? reason}) async {
    final data = await _api.post(
      '/api/rep-posts/comments/$commentId/report',
      body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return data['reported'] == true;
  }

  Future<FavoritesResult> fetchFavorites({String type = 'all'}) async {
    final q = type == 'all' ? '' : '?type=$type';
    final data = await _api.get('/api/me/favorites$q');
    List<RepPost> parse(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => RepPost.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return FavoritesResult(
      saved: parse(data['saved']),
      liked: parse(data['liked']),
    );
  }
}
