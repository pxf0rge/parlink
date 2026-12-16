import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink/core/config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharafApiException implements Exception {
  final String code;
  final String message;
  final int statusCode;

  const SharafApiException(
    this.message, {
    this.code = 'ERROR',
    this.statusCode = 400,
  });

  @override
  String toString() => message;
}

class SharafApiClient {
  final http.Client _client;
  static const String _tokenKey = 'sharaf_auth_token';

  SharafApiClient({http.Client? client}) : _client = client ?? http.Client();

  String get _baseUrl => ApiConfig.baseUrl;

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token != null && token.isNotEmpty) {
      return token;
    }
    return prefs.getString('parlink_access_token');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Map<String, dynamic> _extractMap(Map<String, dynamic> res) {
    final nested = res['data'];
    if (nested is Map<String, dynamic>) {
      return nested;
    }
    return res;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };

    if (requiresAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      final Future<http.Response> request;
      switch (method.toUpperCase()) {
        case 'GET':
          request = _client.get(uri, headers: headers);
          break;
        case 'POST':
          request = _client.post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'PUT':
          request = _client.put(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          );
          break;
        case 'DELETE':
          request = _client.delete(uri, headers: headers);
          break;
        default:
          throw SharafApiException('روش HTTP نامعتبر است: $method');
      }
      // بدون timeout، در صورت قطع شبکه یا سرور بی‌پاسخ، درخواست تا بی‌نهایت معلق می‌ماند
      response = await request.timeout(ApiConfig.receiveTimeout);
    } on TimeoutException {
      throw const SharafApiException(
        'پاسخی از سرور دریافت نشد. اتصال شبکه را بررسی کنید.',
        code: 'TIMEOUT',
        statusCode: 408,
      );
    } catch (e) {
      if (e is SharafApiException) rethrow;
      throw SharafApiException('خطا در برقراری ارتباط با سرور: $e');
    }

    Map<String, dynamic> decoded;
    try {
      decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw SharafApiException(
        'پاسخ سرور نامعتبر است (کد ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 400 || decoded['success'] == false) {
      final msg = decoded['message']?.toString() ?? 'خطای ناشناخته از سرور';
      final code = decoded['code']?.toString() ?? 'HTTP_${response.statusCode}';
      throw SharafApiException(
        msg,
        code: code,
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }

  // --- Auth Endpoints ---

  Future<Map<String, dynamic>> sendOtp(String phone) async {
    return _request(
      'POST',
      '/api/sharaf/auth/send-otp',
      body: {'phone': phone},
      requiresAuth: false,
    );
  }

  Future<Map<String, dynamic>> verifyOtp(String phone, String code) async {
    final res = await _request(
      'POST',
      '/api/sharaf/auth/verify-otp',
      body: {'phone': phone, 'code': code},
      requiresAuth: false,
    );

    final data = res['data'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await saveToken(token);
    }
    return data;
  }

  Future<Map<String, dynamic>> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/auth/onboard',
      body: {
        'full_name': fullName,
        'role_id': roleId,
        'organization': organization ?? '',
        'title': title ?? '',
        'expertise_area': expertiseArea ?? '',
      },
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> getMe() async {
    final res = await _request('GET', '/api/sharaf/auth/me');
    return _extractMap(res);
  }

  // --- Issues & Invitations ---

  Future<List<dynamic>> getIssues({
    String? priority,
    String? search,
    String? category,
  }) async {
    final params = <String, String>{};
    if (priority != null && priority.trim().isNotEmpty) {
      params['priority'] = priority.trim();
    }
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    final query = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final res = await _request('GET', '/api/sharaf/issues$query');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> getMyIssueProposals() async {
    final res = await _request('GET', '/api/sharaf/issues/proposals/my');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> getMyInvitations() async {
    final res = await _request('GET', '/api/sharaf/invitations/my');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> getMyCollaborations() async {
    final res = await _request('GET', '/api/sharaf/collaborations/my');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getIssueDetail(String issueId) async {
    final res = await _request('GET', '/api/sharaf/issues/$issueId');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> applyToIssue(
    String issueId, {
    int? invitationId,
    bool claimedTask = false,
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/issues/$issueId/apply',
      body: {'invitation_id': ?invitationId, 'claimed_task': claimedTask},
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> respondInvitation(
    int invitationId,
    String action,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/invitations/$invitationId/respond',
      body: {'action': action},
    );
    return _extractMap(res);
  }

  // --- Records & Workspace ---

  Future<Map<String, dynamic>> createRecord({
    required String issueId,
    required String kind,
    required String title,
    required Map<String, dynamic> fields,
    String visibility = 'group_only',
    String status = 'submitted',
  }) async {
    final normalizedStatus = (status == 'draft' || visibility == 'draft')
        ? 'draft'
        : status;
    final normalizedVisibility = visibility == 'draft'
        ? 'group_only'
        : visibility;
    final res = await _request(
      'POST',
      '/api/sharaf/records',
      body: {
        'issue_id': issueId,
        'kind': kind,
        'title': title,
        'fields': fields,
        'visibility': normalizedVisibility,
        'status': normalizedStatus,
      },
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> updateRecord(
    String recordId, {
    required String title,
    required Map<String, dynamic> fields,
    String? changeSummary,
    String? visibility,
    String? status,
  }) async {
    final normalizedStatus = (status == 'draft' || visibility == 'draft')
        ? 'draft'
        : status;
    final normalizedVisibility = visibility == 'draft'
        ? 'group_only'
        : visibility;
    final res = await _request(
      'PUT',
      '/api/sharaf/records/$recordId',
      body: {
        'title': title,
        'fields': fields,
        'change_summary': ?changeSummary,
        'visibility': ?normalizedVisibility,
        'status': ?normalizedStatus,
      },
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getMyRecords() async {
    final res = await _request('GET', '/api/sharaf/records/my');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getRecordDetail(String recordId) async {
    final res = await _request('GET', '/api/sharaf/records/$recordId');
    return _extractMap(res);
  }

  // --- Workspace Overview & Discussion Messages ---

  Future<Map<String, dynamic>> getWorkspaceOverview(String issueId) async {
    final res = await _request(
      'GET',
      '/api/sharaf/workspace/$issueId/overview',
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getWorkspaceMessages(String issueId) async {
    final res = await _request(
      'GET',
      '/api/sharaf/workspace/$issueId/messages',
      requiresAuth: true,
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> sendWorkspaceMessage(
    String issueId,
    String messageText,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workspace/$issueId/messages',
      body: {'message_text': messageText},
    );
    return _extractMap(res);
  }

  // --- Gamification, Home Overview & Events ---

  Future<Map<String, dynamic>> getGamificationStatus() async {
    final res = await _request('GET', '/api/sharaf/gamification/status');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> getHomeOverview() async {
    final res = await _request('GET', '/api/sharaf/home/overview');
    return _extractMap(res);
  }

  Future<List<dynamic>> getEvents({String? issueId, String? roleId}) async {
    final params = <String, String>{};
    if (issueId != null && issueId.trim().isNotEmpty) {
      params['issue_id'] = issueId.trim();
    }
    if (roleId != null && roleId.trim().isNotEmpty) {
      params['role_id'] = roleId.trim();
    }
    final query = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final res = await _request(
      'GET',
      '/api/sharaf/events$query',
      requiresAuth: false,
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  // --- Specialized Studios: Education (Phase 20) ---

  Future<Map<String, dynamic>> getCurrentMission() async {
    final res = await _request('GET', '/api/sharaf/education/missions/current');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> getStudentTasks() async {
    final res = await _request('GET', '/api/sharaf/education/tasks');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> progressMission(
    int stage, {
    Map<String, dynamic>? data,
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/education/missions/progress',
      body: {'stage': stage, ...?data},
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> claimStudentTask(int taskId) async {
    final res = await _request(
      'POST',
      '/api/sharaf/education/tasks/claim',
      body: {'task_id': taskId},
    );
    return _extractMap(res);
  }

  // --- Specialized Studios: Civic & Media (Phase 20 & 21) ---

  Future<List<dynamic>> getFieldBoard({String? province}) async {
    final path = province != null && province.isNotEmpty
        ? '/api/sharaf/civic/field-board?province=${Uri.encodeComponent(province)}'
        : '/api/sharaf/civic/field-board';
    final res = await _request('GET', path);
    final data = res['data'];
    if (data is Map<String, dynamic> && data['reports'] is List<dynamic>) {
      return data['reports'] as List<dynamic>;
    }
    if (data is List<dynamic>) {
      return data;
    }
    if (res['reports'] is List<dynamic>) {
      return res['reports'] as List<dynamic>;
    }
    return const [];
  }

  Future<Map<String, dynamic>> submitFieldReport({
    required String province,
    required String location,
    required String description,
    required bool isAnonymous,
    List<String>? tags,
  }) async {
    final cleanLocation = location.trim();
    final cleanDesc = description.trim();
    final res = await _request(
      'POST',
      '/api/sharaf/civic/field-report',
      body: {
        'title': cleanLocation.isNotEmpty ? cleanLocation : cleanDesc,
        'province': province,
        'location_province': province,
        'location': cleanLocation.isNotEmpty ? cleanLocation : province,
        'description': cleanDesc,
        'observations': cleanDesc,
        'is_anonymous': isAnonymous,
        'safe': isAnonymous,
        'tags': ?tags,
      },
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> getPresskit(String issueId) async {
    final res = await _request(
      'GET',
      '/api/sharaf/media/presskit/$issueId',
      requiresAuth: false,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> submitMediaInquiry(
    String issueId,
    String questions, {
    String? targetMinistry,
  }) async {
    final body = <String, dynamic>{
      'issue_id': issueId,
      'questions': questions,
      'target_ministry': ?targetMinistry,
    };

    final trimmed = questions.trim();
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final parsed = jsonDecode(trimmed);
        if (parsed is Map) {
          final title = parsed['title']?.toString().trim() ?? '';
          final pressAngle = parsed['press_angle']?.toString().trim() ?? '';
          final targetCommission =
              parsed['target_commission']?.toString().trim() ?? '';
          final evidenceSummary =
              parsed['evidence_summary']?.toString().trim() ?? '';
          if (title.isNotEmpty) body['title'] = title;
          if (pressAngle.isNotEmpty) body['press_angle'] = pressAngle;
          if (targetCommission.isNotEmpty) {
            body['target_commission'] = targetCommission;
            body['target_ministry'] ??= targetCommission;
          }
          if (evidenceSummary.isNotEmpty) {
            body['evidence_summary'] = evidenceSummary;
            body['questions'] = evidenceSummary;
          }
        }
      } catch (_) {}
    }

    final res = await _request('POST', '/api/sharaf/media/inquiry', body: body);
    return _extractMap(res);
  }

  // --- Specialized Studios: Parliament Pipeline (Phase 21) ---

  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async {
    final res = await _request(
      'GET',
      '/api/sharaf/parliament/pipeline/$issueId',
      requiresAuth: false,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> submitMpInquiry(
    String packetId,
    String questionText,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/parliament/packet/$packetId/mp-inquiry',
      body: {'question_text': questionText},
      requiresAuth: true,
    );
    return _extractMap(res);
  }

  // --- Specialized Studios: AI Policy Assistant (Phase 22) ---

  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/ai/generate',
      body: {'issue_id': issueId, 'mode': mode, 'topic': topic, 'text': text},
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getSavedAiDrafts() async {
    final res = await _request('GET', '/api/sharaf/ai/saved-drafts');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<void> deleteSavedAiDraft(int draftId) async {
    await _request('DELETE', '/api/sharaf/ai/saved-drafts/$draftId');
  }

  // --- Multi-Perspective Profile (Phase 23) ---

  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer}) async {
    final query = viewer != null ? '?viewer=$viewer' : '';
    final res = await _request('GET', '/api/sharaf/profile/$userId$query');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> updatePrivacy(Map<String, bool> settings) async {
    final res = await _request(
      'PUT',
      '/api/sharaf/profile/privacy',
      body: settings,
    );
    return res['data'] as Map<String, dynamic>? ?? res;
  }

  Future<Map<String, dynamic>> addPortfolioWork({
    required String title,
    String? workType,
    String? summary,
    String? result,
    String? roleContribution,
    String? url,
    String audience = 'all',
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/profile/works',
      body: {
        'title': title,
        'work_type': workType ?? 'پروژه',
        'summary': summary ?? '',
        'result': result ?? '',
        'role_contribution': roleContribution ?? '',
        'url': ?url,
        'audience': audience,
      },
    );
    return res['data'] as Map<String, dynamic>? ?? res;
  }

  Future<Map<String, dynamic>> addPost({
    required String title,
    required String body,
    String format = 'یادداشت',
    String audience = 'all',
  }) async {
    final res = await _request(
      'POST',
      '/api/sharaf/profile/posts',
      body: {
        'title': title,
        'body': body,
        'format': format,
        'audience': audience,
      },
    );
    return res['data'] as Map<String, dynamic>? ?? res;
  }

  // --- Gamification Quests (Phase 24) ---

  Future<Map<String, dynamic>> claimQuest(String questId) async {
    final res = await _request(
      'POST',
      '/api/sharaf/gamification/claim-quest',
      body: {'quest_id': questId},
    );
    return res['data'] as Map<String, dynamic>? ?? res;
  }

  // --- Admin User Management & Storage ---

  Future<List<Map<String, dynamic>>> searchUsers(String? query) async {
    final q = query != null && query.isNotEmpty
        ? '?q=${Uri.encodeComponent(query)}'
        : '';
    final res = await _request('GET', '/api/sharaf/admin/users$q');
    final list = res['data'] as List<dynamic>? ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> promoteUserRole(
    int userId,
    String roleId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/admin/users/role',
      body: {'user_id': userId, 'role_id': roleId},
    );
    return res['data'] as Map<String, dynamic>? ?? res;
  }

  Future<Map<String, dynamic>> uploadFile(
    List<int> bytes,
    String filename,
  ) async {
    final uri = Uri.parse('$_baseUrl/api/sharaf/upload');
    final token = await getToken();
    final request = http.MultipartRequest('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    final streamedResponse = await _client
        .send(request)
        .timeout(ApiConfig.receiveTimeout);
    final response = await http.Response.fromStream(
      streamedResponse,
    ).timeout(ApiConfig.receiveTimeout);
    Map<String, dynamic> decoded;
    try {
      decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw SharafApiException(
        'پاسخ سرور هنگام بارگذاری فایل نامعتبر است (کد ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode >= 400 || decoded['success'] == false) {
      throw SharafApiException(
        decoded['message'] as String? ?? 'خطا در بارگذاری فایل',
        statusCode: response.statusCode,
      );
    }
    final dataMap = decoded['data'] as Map<String, dynamic>?;
    final url = dataMap?['url']?.toString() ?? decoded['url']?.toString() ?? '';
    if (url.trim().isEmpty) {
      throw SharafApiException('آدرس فایل بارگذاری‌شده از سرور دریافت نشد.');
    }
    return decoded;
  }

  String getDigestPdfUrl(String issueId) {
    return '$_baseUrl/api/sharaf/parliament/digest/$issueId.pdf';
  }

  // --- Workgroup Management (P1.1 - P1.4) ---

  Future<List<dynamic>> getWorkgroups() async {
    final res = await _request('GET', '/api/sharaf/workgroups');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getWorkgroupDetail(int workgroupId) async {
    final res = await _request('GET', '/api/sharaf/workgroups/$workgroupId');
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> updateWorkgroup(
    int workgroupId, {
    String? nameFa,
    String? targetRole,
  }) async {
    final body = <String, dynamic>{};
    if (nameFa != null) body['name_fa'] = nameFa;
    if (targetRole != null) body['target_role'] = targetRole;
    final res = await _request(
      'PUT',
      '/api/sharaf/workgroups/$workgroupId',
      body: body,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> archiveWorkgroup(int workgroupId) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/archive',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> reactivateWorkgroup(int workgroupId) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/reactivate',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> applyToWorkgroup(
    int workgroupId, {
    String? message,
  }) async {
    final body = <String, dynamic>{};
    if (message != null && message.trim().isNotEmpty) {
      body['message'] = message.trim();
    }
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/apply',
      body: body,
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getMyWorkgroupApplications() async {
    final res = await _request('GET', '/api/sharaf/workgroups/applications/my');
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> getWorkgroupApplications(
    int workgroupId, {
    String status = 'pending',
  }) async {
    final q = Uri.encodeQueryComponent(status);
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/$workgroupId/applications?status=$q',
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getWorkgroupApplicationDetail(
    int applicationId,
  ) async {
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/applications/$applicationId',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> cancelWorkgroupApplication(
    int applicationId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/applications/$applicationId/cancel',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> approveWorkgroupApplication(
    int applicationId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/applications/$applicationId/approve',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> rejectWorkgroupApplication(
    int applicationId, {
    String? rejectionReason,
  }) async {
    final body = <String, dynamic>{};
    if (rejectionReason != null && rejectionReason.trim().isNotEmpty) {
      body['rejection_reason'] = rejectionReason.trim();
    }
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/applications/$applicationId/reject',
      body: body,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> createWorkgroupInvitation(
    int workgroupId, {
    required int targetUserId,
    String targetRole = 'member',
    String? message,
    int expiresInDays = 7,
  }) async {
    final body = <String, dynamic>{
      'target_user_id': targetUserId,
      'target_role': targetRole,
      'expires_in_days': expiresInDays,
      if (message != null && message.trim().isNotEmpty)
        'message': message.trim(),
    };
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/invitations',
      body: body,
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getWorkgroupInvitations(
    int workgroupId, {
    String status = 'pending',
  }) async {
    final q = Uri.encodeQueryComponent(status);
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/$workgroupId/invitations?status=$q',
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> getMyWorkgroupInvitations({String? status}) async {
    final q = (status != null && status.isNotEmpty)
        ? '?status=${Uri.encodeQueryComponent(status)}'
        : '';
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/invitations/my$q',
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getWorkgroupInvitationDetail(
    int invitationId,
  ) async {
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/invitations/$invitationId',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> acceptWorkgroupInvitation(
    int invitationId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/invitations/$invitationId/accept',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> declineWorkgroupInvitation(
    int invitationId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/invitations/$invitationId/decline',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> revokeWorkgroupInvitation(
    int invitationId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/invitations/$invitationId/revoke',
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getWorkgroupMembers(
    int workgroupId, {
    String status = 'active',
    int page = 1,
    int limit = 20,
  }) async {
    final q = Uri.encodeQueryComponent(status);
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/$workgroupId/members?status=$q&page=$page&limit=$limit',
    );
    return res['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> getWorkgroupMemberDetail(
    int workgroupId,
    int userId,
  ) async {
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/$workgroupId/members/$userId',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> changeWorkgroupMemberRole(
    int workgroupId,
    int userId,
    String role,
  ) async {
    final res = await _request(
      'PUT',
      '/api/sharaf/workgroups/$workgroupId/members/$userId/role',
      body: {'role': role},
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> suspendWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  }) async {
    final body = <String, dynamic>{};
    if (reason != null && reason.trim().isNotEmpty)
      body['reason'] = reason.trim();
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/members/$userId/suspend',
      body: body,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> restoreWorkgroupMember(
    int workgroupId,
    int userId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/members/$userId/restore',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> removeWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  }) async {
    final body = <String, dynamic>{};
    if (reason != null && reason.trim().isNotEmpty)
      body['reason'] = reason.trim();
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/members/$userId/remove',
      body: body,
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> leaveWorkgroup(int workgroupId) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/leave',
    );
    return _extractMap(res);
  }

  Future<Map<String, dynamic>> transferWorkgroupLeadership(
    int workgroupId,
    int targetUserId,
  ) async {
    final res = await _request(
      'POST',
      '/api/sharaf/workgroups/$workgroupId/transfer-leadership',
      body: {'target_user_id': targetUserId},
    );
    return _extractMap(res);
  }

  Future<List<dynamic>> getWorkgroupActivity(
    int workgroupId, {
    String? eventType,
    int page = 1,
    int limit = 20,
  }) async {
    final et = (eventType != null && eventType.trim().isNotEmpty)
        ? '&event_type=${Uri.encodeQueryComponent(eventType.trim())}'
        : '';
    final res = await _request(
      'GET',
      '/api/sharaf/workgroups/$workgroupId/activity?page=$page&limit=$limit$et',
    );
    return res['data'] as List<dynamic>? ?? [];
  }
}
