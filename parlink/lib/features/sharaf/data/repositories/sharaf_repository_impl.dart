import 'dart:convert';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharafRepositoryImpl implements SharafRepository {
  final SharafApiClient _apiClient;
  static const String _userCacheKey = 'sharaf_cached_user';
  static const String _loggedOutKey = 'sharaf_logged_out';

  SharafRepositoryImpl({SharafApiClient? apiClient})
    : _apiClient = apiClient ?? SharafApiClient();

  @override
  Future<void> sendOtp(String phone) async {
    await _apiClient.sendOtp(phone);
  }

  @override
  Future<({String token, SharafUserModel? user, bool needsOnboarding})>
  verifyOtp(String phone, String code) async {
    final res = await _apiClient.verifyOtp(phone, code);
    final token = res['token']?.toString() ?? '';
    final needsOnboarding = res['needs_onboarding'] == true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loggedOutKey, false);

    SharafUserModel? user;
    if (res['user'] != null && res['user'] is Map<String, dynamic>) {
      user = SharafUserModel.fromJson(res['user'] as Map<String, dynamic>);
      await _cacheUser(user);
    }

    return (token: token, user: user, needsOnboarding: needsOnboarding);
  }

  @override
  Future<SharafUserModel> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    final res = await _apiClient.onboard(
      fullName: fullName,
      roleId: roleId,
      organization: organization,
      title: title,
      expertiseArea: expertiseArea,
    );

    final user = SharafUserModel.fromJson(res['user'] as Map<String, dynamic>);
    await _cacheUser(user);
    return user;
  }

  @override
  Future<SharafUserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userCacheKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return SharafUserModel.fromJson(decoded);
      } catch (_) {}
    }

    final mainUserRaw = prefs.getString('parlink_user_json');
    if (mainUserRaw != null && mainUserRaw.isNotEmpty) {
      // اگر کاربر عمداً از شرف خارج شده باشد، نباید با توکن حساب اصلی دوباره وارد شود
      if (prefs.getBool(_loggedOutKey) == true) {
        return null;
      }
      try {
        final decoded = jsonDecode(mainUserRaw) as Map<String, dynamic>;
        final roleId = decoded['sharafRoleId']?.toString();
        if (roleId != null && roleId.isNotEmpty && roleId != 'citizen') {
          // کاربر از حساب اصلی پارلینک وارد شده است؛ ابتدا نمایه واقعی شرف را از سرور می‌گیریم
          // تا شناسهٔ درست (sharaf_users.id) کش شود.
          try {
            return await fetchCurrentUser();
          } catch (_) {
            // اگر سرور نمایه را برنگرداند، با اطلاعات نشست اصلی وارد می‌شویم
            // تا کاربر پشت لودینگ یا خطای ورود نماند.
            return _userFromMainSession(decoded, roleId);
          }
        }
      } catch (_) {}
    }
    return null;
  }

  SharafUserModel _userFromMainSession(
    Map<String, dynamic> decoded,
    String roleId,
  ) {
    final rawId = decoded['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '0') ?? 0;
    final first = decoded['firstName']?.toString() ?? '';
    final last = decoded['lastName']?.toString() ?? '';
    final composedName = '$first $last'.trim();

    return SharafUserModel(
      id: parsedId,
      phone: decoded['phoneNumber']?.toString() ?? '',
      fullName: decoded['fullName']?.toString() ?? composedName,
      roleId: roleId,
      organization: decoded['organization']?.toString(),
      title: decoded['jobTitle']?.toString(),
      expertiseArea: decoded['focusArea']?.toString(),
      avatarUrl:
          decoded['avatarUrl']?.toString() ?? decoded['avatar_url']?.toString(),
    );
  }

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    final res = await _apiClient.getMe();
    final user = SharafUserModel.fromJson(res['user'] as Map<String, dynamic>);
    await _cacheUser(user);
    return user;
  }

  @override
  Future<void> logout() async {
    await _apiClient.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userCacheKey);
    await prefs.setBool(_loggedOutKey, true);
  }

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() => fetchStrategicIssues();

  Future<List<SharafIssueModel>> fetchStrategicIssues({
    String? priority,
    String? search,
    String? category,
  }) async {
    final list = await _apiClient.getIssues(
      priority: priority,
      search: search,
      category: category,
    );
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => SharafIssueModel.fromJson(j))
        .toList();
  }

  Future<List<SharafRecordModel>> fetchMyIssueProposals() async {
    final list = await _apiClient.getMyIssueProposals();
    return list
        .whereType<Map<String, dynamic>>()
        .map((r) => SharafRecordModel.fromJson(r))
        .toList();
  }

  @override
  Future<
    ({
      SharafIssueModel issue,
      List<SharafWorkgroupModel> workgroups,
      List<SharafInvitationModel> invitations,
      String? userJoinStatus,
    })
  >
  getIssueDetail(String issueId) async {
    final res = await _apiClient.getIssueDetail(issueId);
    final issue = SharafIssueModel.fromJson(
      res['issue'] as Map<String, dynamic>? ?? {},
    );
    final rawWg = res['workgroups'] as List<dynamic>? ?? [];
    final workgroups = rawWg
        .whereType<Map<String, dynamic>>()
        .map((w) => SharafWorkgroupModel.fromJson(w))
        .toList();

    final rawInv = res['invitations'] as List<dynamic>? ?? [];
    final invitations = rawInv
        .whereType<Map<String, dynamic>>()
        .map((i) => SharafInvitationModel.fromJson(i))
        .toList();

    final userJoinStatus = res['user_join_status']?.toString();

    return (
      issue: issue,
      workgroups: workgroups,
      invitations: invitations,
      userJoinStatus: userJoinStatus,
    );
  }

  @override
  Future<void> applyToIssue(
    String issueId, {
    int? invitationId,
    bool claimedTask = false,
  }) async {
    await _apiClient.applyToIssue(
      issueId,
      invitationId: invitationId,
      claimedTask: claimedTask,
    );
  }

  @override
  Future<void> respondInvitation(int invitationId, String action) async {
    await _apiClient.respondInvitation(invitationId, action);
  }

  Future<List<SharafInvitationModel>> fetchMyInvitations() async {
    final list = await _apiClient.getMyInvitations();
    return list
        .whereType<Map<String, dynamic>>()
        .map((i) => SharafInvitationModel.fromJson(i))
        .toList();
  }

  Future<List<Map<String, dynamic>>> fetchMyCollaborations() async {
    final list = await _apiClient.getMyCollaborations();
    return list.whereType<Map<String, dynamic>>().toList();
  }

  @override
  Future<SharafRecordModel> createRecord({
    required String issueId,
    required String kind,
    required String title,
    required Map<String, dynamic> fields,
    String visibility = 'group_only',
    String status = 'submitted',
  }) async {
    final res = await _apiClient.createRecord(
      issueId: issueId,
      kind: kind,
      title: title,
      fields: fields,
      visibility: visibility,
      status: status,
    );
    final rec = res['record'] as Map<String, dynamic>? ?? res;
    return SharafRecordModel.fromJson(rec);
  }

  @override
  Future<SharafRecordModel> updateRecord(
    String recordId, {
    required String title,
    required Map<String, dynamic> fields,
    String? changeSummary,
    String? visibility,
    String? status,
  }) async {
    final res = await _apiClient.updateRecord(
      recordId,
      title: title,
      fields: fields,
      changeSummary: changeSummary,
      visibility: visibility,
      status: status,
    );
    final rec = res['record'] as Map<String, dynamic>? ?? res;
    return SharafRecordModel.fromJson(rec);
  }

  @override
  Future<List<SharafRecordModel>> getMyRecords() async {
    final list = await _apiClient.getMyRecords();
    return list
        .whereType<Map<String, dynamic>>()
        .map((r) => SharafRecordModel.fromJson(r))
        .toList();
  }

  @override
  Future<SharafRecordModel> getRecordDetail(String recordId) async {
    final res = await _apiClient.getRecordDetail(recordId);
    final rec = res['record'] as Map<String, dynamic>? ?? res;
    return SharafRecordModel.fromJson(rec);
  }

  @override
  Future<Map<String, dynamic>> getWorkspaceOverview(String issueId) async {
    return _apiClient.getWorkspaceOverview(issueId);
  }

  @override
  Future<List<Map<String, dynamic>>> getWorkspaceMessages(
    String issueId,
  ) async {
    final list = await _apiClient.getWorkspaceMessages(issueId);
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> sendWorkspaceMessage(
    String issueId,
    String message,
  ) async {
    return _apiClient.sendWorkspaceMessage(issueId, message);
  }

  @override
  Future<List<SharafNoticeModel>> getNotices() async {
    try {
      final invitations = await _apiClient.getMyInvitations();
      final list = <SharafNoticeModel>[];
      for (final item in invitations) {
        if (item is Map<String, dynamic>) {
          list.add(
            SharafNoticeModel(
              id: 'inv_${item['id']}',
              title: item['title_fa']?.toString() ?? 'دعوت‌نامه رسمی کارگروه',
              body: item['task_description_fa']?.toString() ?? '',
              type: 'invitation',
              issueId: item['issue_id']?.toString(),
              issueTitle: item['issue_title']?.toString(),
              createdAt:
                  DateTime.tryParse(item['created_at']?.toString() ?? '') ??
                  DateTime.now(),
            ),
          );
        }
      }
      return list;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async {
    try {
      return await _apiClient.getGamificationStatus();
    } catch (_) {
      return {};
    }
  }

  @override
  Future<Map<String, dynamic>> getHomeOverview() async {
    try {
      return await _apiClient.getHomeOverview();
    } catch (_) {
      return {};
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getEvents({String? issueId}) async {
    try {
      final list = await _apiClient.getEvents(issueId: issueId);
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // --- Specialized Studios Implementations ---

  @override
  Future<Map<String, dynamic>> getCurrentMission() async {
    return _apiClient.getCurrentMission();
  }

  @override
  Future<Map<String, dynamic>> progressMission(
    int stage, {
    Map<String, dynamic>? data,
  }) async {
    return _apiClient.progressMission(stage, data: data);
  }

  @override
  Future<Map<String, dynamic>> getStudentTasks() async {
    return _apiClient.getStudentTasks();
  }

  @override
  Future<Map<String, dynamic>> claimStudentTask(int taskId) async {
    return _apiClient.claimStudentTask(taskId);
  }

  @override
  Future<List<Map<String, dynamic>>> getFieldBoard({String? province}) async {
    final list = await _apiClient.getFieldBoard(province: province);
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<void> submitFieldReport({
    required String province,
    required String location,
    required String description,
    required bool isAnonymous,
    List<String>? tags,
  }) async {
    await _apiClient.submitFieldReport(
      province: province,
      location: location,
      description: description,
      isAnonymous: isAnonymous,
      tags: tags,
    );
  }

  @override
  Future<Map<String, dynamic>> getPresskit(String issueId) async {
    return _apiClient.getPresskit(issueId);
  }

  @override
  Future<void> submitMediaInquiry(
    String issueId,
    String questions, {
    String? targetMinistry,
  }) async {
    await _apiClient.submitMediaInquiry(
      issueId,
      questions,
      targetMinistry: targetMinistry,
    );
  }

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async {
    return _apiClient.getParliamentPipeline(issueId);
  }

  @override
  Future<Map<String, dynamic>> submitMpInquiry(
    String packetId,
    String questionText,
  ) async {
    return _apiClient.submitMpInquiry(packetId, questionText);
  }

  @override
  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async {
    return _apiClient.generateAiPolicyDraft(
      issueId: issueId,
      mode: mode,
      topic: topic,
      text: text,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getSavedAiDrafts() async {
    final list = await _apiClient.getSavedAiDrafts();
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<void> deleteSavedAiDraft(int draftId) async {
    await _apiClient.deleteSavedAiDraft(draftId);
  }

  // --- Multi-Perspective Profile (Phase 23) ---

  @override
  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer}) async {
    return _apiClient.getProfile(userId, viewer: viewer);
  }

  @override
  Future<void> updatePrivacy(Map<String, bool> settings) async {
    await _apiClient.updatePrivacy(settings);
  }

  @override
  Future<Map<String, dynamic>> addPortfolioWork({
    required String title,
    String? workType,
    String? summary,
    String? result,
    String? roleContribution,
    String? url,
    String audience = 'all',
  }) async {
    return _apiClient.addPortfolioWork(
      title: title,
      workType: workType,
      summary: summary,
      result: result,
      roleContribution: roleContribution,
      url: url,
      audience: audience,
    );
  }

  @override
  Future<Map<String, dynamic>> addPost({
    required String title,
    required String body,
    String format = 'یادداشت',
    String audience = 'all',
  }) async {
    return _apiClient.addPost(
      title: title,
      body: body,
      format: format,
      audience: audience,
    );
  }

  // --- Gamification Quests (Phase 24) ---

  @override
  Future<Map<String, dynamic>> claimQuest(String questId) async {
    return _apiClient.claimQuest(questId);
  }

  // --- Admin User Management & Storage ---

  @override
  Future<List<Map<String, dynamic>>> searchUsers({String? query}) async {
    return _apiClient.searchUsers(query);
  }

  @override
  Future<void> promoteUserRole(int userId, String roleId) async {
    await _apiClient.promoteUserRole(userId, roleId);
  }

  @override
  Future<String> uploadFile(List<int> bytes, String filename) async {
    final res = await _apiClient.uploadFile(bytes, filename);
    final url =
        (res['data'] is Map<String, dynamic> && res['data']['url'] != null)
        ? res['data']['url'].toString().trim()
        : (res['url']?.toString().trim() ?? '');
    if (url.isEmpty) {
      throw Exception('لینک فایل آپلودشده معتبر نیست.');
    }
    return url;
  }

  @override
  String getDigestPdfUrl(String issueId) {
    return _apiClient.getDigestPdfUrl(issueId);
  }

  // --- Workgroup Management (P1.1 - P1.4) ---

  @override
  Future<List<SharafWorkgroupModel>> getWorkgroups() async {
    final list = await _apiClient.getWorkgroups();
    return list
        .whereType<Map>()
        .map((e) => SharafWorkgroupModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<SharafWorkgroupModel> getWorkgroupDetail(int workgroupId) async {
    final map = await _apiClient.getWorkgroupDetail(workgroupId);
    return SharafWorkgroupModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupModel> updateWorkgroup(
    int workgroupId, {
    String? nameFa,
    String? targetRole,
  }) async {
    final map = await _apiClient.updateWorkgroup(
      workgroupId,
      nameFa: nameFa,
      targetRole: targetRole,
    );
    return SharafWorkgroupModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupModel> archiveWorkgroup(int workgroupId) async {
    final map = await _apiClient.archiveWorkgroup(workgroupId);
    return SharafWorkgroupModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupModel> reactivateWorkgroup(int workgroupId) async {
    final map = await _apiClient.reactivateWorkgroup(workgroupId);
    return SharafWorkgroupModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupApplicationModel> applyToWorkgroup(
    int workgroupId, {
    String? message,
  }) async {
    final map = await _apiClient.applyToWorkgroup(
      workgroupId,
      message: message,
    );
    return SharafWorkgroupApplicationModel.fromJson(map);
  }

  @override
  Future<List<SharafWorkgroupApplicationModel>>
  getMyWorkgroupApplications() async {
    final list = await _apiClient.getMyWorkgroupApplications();
    return list
        .whereType<Map>()
        .map(
          (e) => SharafWorkgroupApplicationModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<List<SharafWorkgroupApplicationModel>> getWorkgroupApplications(
    int workgroupId, {
    String status = 'pending',
  }) async {
    final list = await _apiClient.getWorkgroupApplications(
      workgroupId,
      status: status,
    );
    return list
        .whereType<Map>()
        .map(
          (e) => SharafWorkgroupApplicationModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<SharafWorkgroupApplicationModel> getWorkgroupApplicationDetail(
    int applicationId,
  ) async {
    final map = await _apiClient.getWorkgroupApplicationDetail(applicationId);
    return SharafWorkgroupApplicationModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupApplicationModel> cancelWorkgroupApplication(
    int applicationId,
  ) async {
    final map = await _apiClient.cancelWorkgroupApplication(applicationId);
    return SharafWorkgroupApplicationModel.fromJson(map);
  }

  @override
  Future<Map<String, dynamic>> approveWorkgroupApplication(
    int applicationId,
  ) async {
    return _apiClient.approveWorkgroupApplication(applicationId);
  }

  @override
  Future<SharafWorkgroupApplicationModel> rejectWorkgroupApplication(
    int applicationId, {
    String? rejectionReason,
  }) async {
    final map = await _apiClient.rejectWorkgroupApplication(
      applicationId,
      rejectionReason: rejectionReason,
    );
    return SharafWorkgroupApplicationModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupInvitationModel> createWorkgroupInvitation(
    int workgroupId, {
    required int targetUserId,
    String targetRole = 'member',
    String? message,
    int expiresInDays = 7,
  }) async {
    final map = await _apiClient.createWorkgroupInvitation(
      workgroupId,
      targetUserId: targetUserId,
      targetRole: targetRole,
      message: message,
      expiresInDays: expiresInDays,
    );
    return SharafWorkgroupInvitationModel.fromJson(map);
  }

  @override
  Future<List<SharafWorkgroupInvitationModel>> getWorkgroupInvitations(
    int workgroupId, {
    String status = 'pending',
  }) async {
    final list = await _apiClient.getWorkgroupInvitations(
      workgroupId,
      status: status,
    );
    return list
        .whereType<Map>()
        .map(
          (e) => SharafWorkgroupInvitationModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<List<SharafWorkgroupInvitationModel>> getMyWorkgroupInvitations({
    String? status,
  }) async {
    final list = await _apiClient.getMyWorkgroupInvitations(status: status);
    return list
        .whereType<Map>()
        .map(
          (e) => SharafWorkgroupInvitationModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  @override
  Future<SharafWorkgroupInvitationModel> getWorkgroupInvitationDetail(
    int invitationId,
  ) async {
    final map = await _apiClient.getWorkgroupInvitationDetail(invitationId);
    return SharafWorkgroupInvitationModel.fromJson(map);
  }

  @override
  Future<Map<String, dynamic>> acceptWorkgroupInvitation(
    int invitationId,
  ) async {
    return _apiClient.acceptWorkgroupInvitation(invitationId);
  }

  @override
  Future<SharafWorkgroupInvitationModel> declineWorkgroupInvitation(
    int invitationId,
  ) async {
    final map = await _apiClient.declineWorkgroupInvitation(invitationId);
    return SharafWorkgroupInvitationModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupInvitationModel> revokeWorkgroupInvitation(
    int invitationId,
  ) async {
    final map = await _apiClient.revokeWorkgroupInvitation(invitationId);
    return SharafWorkgroupInvitationModel.fromJson(map);
  }

  @override
  Future<List<SharafWorkgroupMemberModel>> getWorkgroupMembers(
    int workgroupId, {
    String status = 'active',
    int page = 1,
    int limit = 20,
  }) async {
    final list = await _apiClient.getWorkgroupMembers(
      workgroupId,
      status: status,
      page: page,
      limit: limit,
    );
    return list
        .whereType<Map>()
        .map(
          (e) =>
              SharafWorkgroupMemberModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  @override
  Future<SharafWorkgroupMemberModel> getWorkgroupMemberDetail(
    int workgroupId,
    int userId,
  ) async {
    final map = await _apiClient.getWorkgroupMemberDetail(workgroupId, userId);
    return SharafWorkgroupMemberModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupMemberModel> changeWorkgroupMemberRole(
    int workgroupId,
    int userId,
    String role,
  ) async {
    final map = await _apiClient.changeWorkgroupMemberRole(
      workgroupId,
      userId,
      role,
    );
    return SharafWorkgroupMemberModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupMemberModel> suspendWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  }) async {
    final map = await _apiClient.suspendWorkgroupMember(
      workgroupId,
      userId,
      reason: reason,
    );
    return SharafWorkgroupMemberModel.fromJson(map);
  }

  @override
  Future<SharafWorkgroupMemberModel> restoreWorkgroupMember(
    int workgroupId,
    int userId,
  ) async {
    final map = await _apiClient.restoreWorkgroupMember(workgroupId, userId);
    return SharafWorkgroupMemberModel.fromJson(map);
  }

  @override
  Future<void> removeWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  }) async {
    await _apiClient.removeWorkgroupMember(workgroupId, userId, reason: reason);
  }

  @override
  Future<void> leaveWorkgroup(int workgroupId) async {
    await _apiClient.leaveWorkgroup(workgroupId);
  }

  @override
  Future<SharafWorkgroupModel> transferWorkgroupLeadership(
    int workgroupId,
    int targetUserId,
  ) async {
    final map = await _apiClient.transferWorkgroupLeadership(
      workgroupId,
      targetUserId,
    );
    return SharafWorkgroupModel.fromJson(map);
  }

  @override
  Future<List<SharafWorkgroupActivityModel>> getWorkgroupActivity(
    int workgroupId, {
    String? eventType,
    int page = 1,
    int limit = 20,
  }) async {
    final list = await _apiClient.getWorkgroupActivity(
      workgroupId,
      eventType: eventType,
      page: page,
      limit: limit,
    );
    return list
        .whereType<Map>()
        .map(
          (e) => SharafWorkgroupActivityModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  Future<void> _cacheUser(SharafUserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userCacheKey, jsonEncode(user.toJson()));
  }
}
