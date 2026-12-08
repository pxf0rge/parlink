import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/core/network/progress_multipart_request.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';

class PeopleDialogueRepository {
  PeopleDialogueRepository({
    ApiClient? apiClient,
    AuthSessionStorage? storage,
  })  : _api = apiClient ?? AppServices.apiClient,
        _storage = storage ?? AppServices.sessionStorage;

  final ApiClient _api;
  final AuthSessionStorage _storage;

  Future<List<PeopleTopic>> fetchTopics({String? scope}) async {
    try {
      final query = (scope != null && scope.isNotEmpty) ? '?scope=$scope' : '';
      final data = await _api.get('/api/people-dialogue/topics$query');
      final list = data['topics'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(PeopleTopic.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<({List<PeoplePost> items, int total, int page})> fetchFeed({
    String tab = 'all',
    int? topicId,
    String? query,
    String? district,
    int page = 1,
    int perPage = 20,
    String? scope,
    int? cityId,
  }) async {
    final params = <String, String>{
      'tab': tab,
      'page': '$page',
      'perPage': '$perPage',
      if (scope != null && scope.isNotEmpty) 'scope': scope,
      if (cityId != null && cityId > 0) 'cityId': '$cityId',
      if (topicId != null && topicId > 0) 'topicId': '$topicId',
      if (district != null && district.trim().isNotEmpty) 'district': district.trim(),
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final qs = params.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final data = await _api.get('/api/people-dialogue/feed?$qs');
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeoplePost.fromJson)
        .toList();
    return (
      items: items,
      total: (data['total'] as num?)?.toInt() ?? items.length,
      page: (data['page'] as num?)?.toInt() ?? page,
    );
  }

  Future<List<PeoplePost>> fetchMyPosts({String filter = 'all'}) async {
    final data = await _api.get(
      '/api/people-dialogue/my-activity?kind=posts&filter=$filter',
    );
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeoplePost.fromJson)
        .toList();
    return items;
  }

  Future<List<PeopleMyReplyItem>> fetchMyReplies() async {
    final data = await _api.get('/api/people-dialogue/my-activity?kind=replies');
    return (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeopleMyReplyItem.fromJson)
        .toList();
  }

  Future<List<PeoplePost>> fetchSavedPosts() async {
    final data = await _api.get('/api/people-dialogue/my-activity?kind=saved');
    return (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeoplePost.fromJson)
        .toList();
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> fetchPost(int id) async {
    final data = await _api.get('/api/people-dialogue/posts/$id');
    final post = PeoplePost.fromJson(
      data['post'] as Map<String, dynamic>? ?? const {},
    );
    final replies = (data['replies'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeopleReply.fromJson)
        .toList();
    return (post: post, replies: replies);
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> createPost({
    required String title,
    required String body,
    int? topicId,
    String? topicTitle,
    String? districtLabel,
    String status = 'draft',
    String scope = 'parliament',
    int? cityId,
    int? councilId,
    int? linkedSuggestionId,
    int? linkedLawId,
    int? linkedResolutionId,
    int? linkedCouncilSuggestionId,
    Map<String, dynamic>? poll,
  }) async {
    final data = await _api.post(
      '/api/people-dialogue/posts',
      body: {
        'title': title,
        'body': body,
        'status': status,
        'scope': scope,
        if (cityId != null && cityId > 0) 'cityId': cityId,
        if (councilId != null && councilId > 0) 'councilId': councilId,
        if (topicId != null && topicId > 0) 'topicId': topicId,
        if (topicTitle != null && topicTitle.trim().isNotEmpty)
          'topicTitle': topicTitle.trim(),
        if (districtLabel != null && districtLabel.isNotEmpty)
          'districtLabel': districtLabel,
        if (linkedSuggestionId != null) 'linkedSuggestionId': linkedSuggestionId,
        if (linkedLawId != null) 'linkedLawId': linkedLawId,
        if (linkedResolutionId != null) 'linkedResolutionId': linkedResolutionId,
        if (linkedCouncilSuggestionId != null) 'linkedCouncilSuggestionId': linkedCouncilSuggestionId,
        if (poll != null) 'poll': poll,
      },
    );
    return _parsePostBundle(data);
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> updatePost(
    int id, {
    String? title,
    String? body,
    int? topicId,
    String? topicTitle,
    String? districtLabel,
    int? linkedSuggestionId,
    int? linkedLawId,
    Map<String, dynamic>? poll,
  }) async {
    final data = await _api.patch(
      '/api/people-dialogue/posts/$id',
      body: {
        if (title != null) 'title': title,
        if (body != null) 'body': body,
        if (topicId != null) 'topicId': topicId,
        if (topicTitle != null && topicTitle.trim().isNotEmpty)
          'topicTitle': topicTitle.trim(),
        if (districtLabel != null) 'districtLabel': districtLabel,
        if (linkedSuggestionId != null) 'linkedSuggestionId': linkedSuggestionId,
        if (linkedLawId != null) 'linkedLawId': linkedLawId,
        if (poll != null) 'poll': poll,
      },
    );
    return _parsePostBundle(data);
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> publishPost(int id) async {
    final data = await _api.post('/api/people-dialogue/posts/$id/publish');
    return _parsePostBundle(data);
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> uploadImage({
    required int postId,
    required List<int> bytes,
    required String filename,
  }) async {
    final token = await _storage.readAccessToken();
    final uri =
        Uri.parse('${ApiConfig.baseUrl}/api/people-dialogue/posts/$postId/image');
    final request = ProgressMultipartRequest('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json; charset=utf-8';
    request.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: filename),
    );
    NetworkLogger.logRequest(method: 'POST', uri: uri, body: {'image': filename});
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400 ||
        decoded is! Map<String, dynamic> ||
        decoded['success'] == false) {
      throw ApiException(
        code: decoded is Map ? (decoded['code']?.toString() ?? 'UPLOAD_FAILED') : 'UPLOAD_FAILED',
        message: decoded is Map
            ? (decoded['message']?.toString() ?? 'آپلود تصویر ناموفق بود.')
            : 'آپلود تصویر ناموفق بود.',
        statusCode: response.statusCode,
      );
    }
    return _parsePostBundle(decoded);
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> addReply({
    required int postId,
    required String body,
    int? parentReplyId,
  }) async {
    final data = await _api.post(
      '/api/people-dialogue/posts/$postId/replies',
      body: {
        'body': body,
        if (parentReplyId != null) 'parentReplyId': parentReplyId,
      },
    );
    return _parsePostBundle(data);
  }

  Future<PeoplePost> toggleSave(int postId) async {
    final data = await _api.post('/api/people-dialogue/posts/$postId/save');
    return PeoplePost.fromJson(
      data['post'] as Map<String, dynamic>? ?? const {},
    );
  }

  Future<void> followPost(int postId, {bool follow = true}) async {
    await _api.post(
      '/api/people-dialogue/posts/$postId/follow',
      body: {'follow': follow},
    );
  }

  Future<void> followTopic(int topicId, {bool follow = true}) async {
    await _api.post(
      '/api/people-dialogue/topics/$topicId/follow',
      body: {'follow': follow},
    );
  }

  Future<void> reportPost({
    required int postId,
    required String reason,
    String? note,
  }) async {
    await _api.post(
      '/api/people-dialogue/posts/$postId/report',
      body: {
        'reason': reason,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
  }

  Future<({PeoplePost post, List<PeopleReply> replies})> appealPost({
    required int postId,
    required String explanation,
  }) async {
    final data = await _api.post(
      '/api/people-dialogue/posts/$postId/appeal',
      body: {'explanation': explanation},
    );
    return _parsePostBundle(data);
  }

  Future<Map<String, dynamic>> convertToSuggestion({
    required int postId,
    required String summary,
    String? title,
  }) async {
    final data = await _api.post(
      '/api/people-dialogue/posts/$postId/convert-to-suggestion',
      body: {
        'summary': summary,
        if (title != null && title.isNotEmpty) 'title': title,
      },
    );
    return data;
  }

  Future<PeoplePoll> votePoll({
    required int pollId,
    required int optionId,
  }) async {
    final data = await _api.post(
      '/api/people-dialogue/polls/$pollId/vote',
      body: {'optionId': optionId},
    );
    return PeoplePoll.fromJson(
      data['poll'] as Map<String, dynamic>? ?? const {},
    );
  }

  ({PeoplePost post, List<PeopleReply> replies}) _parsePostBundle(
    Map<String, dynamic> data,
  ) {
    final postMap = data['post'] as Map<String, dynamic>? ?? data;
    final replies = (data['replies'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PeopleReply.fromJson)
        .toList();
    return (post: PeoplePost.fromJson(postMap), replies: replies);
  }

  static const demoTopics = <PeopleTopic>[
    PeopleTopic(id: 1, slug: 'education', title: 'آموزش و مهارت'),
    PeopleTopic(id: 2, slug: 'culture', title: 'فرهنگ و کتاب'),
    PeopleTopic(id: 3, slug: 'transport', title: 'رفت‌وآمد'),
    PeopleTopic(id: 4, slug: 'jobs', title: 'اشتغال'),
    PeopleTopic(id: 5, slug: 'environment', title: 'محیط زیست'),
  ];

  static const _demoTopics = demoTopics;
  static final demoPosts = <PeoplePost>[
    PeoplePost(
      id: 1,
      title: 'کلاس عصر؛ چه مهارتی یاد بگیریم؟',
      body: 'دوستانی که صبح‌ها سر کارند، برای کلاس عصر چه مهارتی را ترجیح می‌دهند؟ تجربه‌تان را بگویید.',
      status: PeoplePostStatus.published,
      author: const PeopleAuthor(id: 1, fullName: 'سارا', role: 'citizen'),
      districtLabel: 'حوزهٔ نمونه',
      topic: const PeopleTopic(id: 1, slug: 'education', title: 'آموزش و مهارت'),
      replyCount: 12,
      saveCount: 5,
      isMine: true,
      publishedAt: null,
      createdAt: null,
    ),
    PeoplePost(
      id: 2,
      title: 'نظرسنجی پیرامون ساعت فعالیت فرهنگسراها',
      body: 'به نظر شما بهترین زمان فعالیت عصرگاهی مراکز فرهنگی چیست؟',
      status: PeoplePostStatus.published,
      author: const PeopleAuthor(id: 2, fullName: 'دفتر مریم راد', role: 'representative'),
      districtLabel: 'حوزهٔ نمونه',
      topic: const PeopleTopic(id: 2, slug: 'culture', title: 'فرهنگ و کتاب'),
      poll: const PeoplePoll(
        id: 1,
        question: 'ساعت مناسب فعالیت فرهنگسرا:',
        totalVotes: 34,
        myOptionId: null,
        options: [
          PeoplePollOption(id: 1, label: '۱۶ الی ۱۸', votes: 14),
          PeoplePollOption(id: 2, label: '۱۸ الی ۲۰', votes: 20),
        ],
      ),
      replyCount: 8,
      saveCount: 3,
      publishedAt: null,
      createdAt: null,
    ),
  ];
  static final _demoPosts = demoPosts;

}
