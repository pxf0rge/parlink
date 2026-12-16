import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';

abstract class SharafRepository {
  Future<void> sendOtp(String phone);
  Future<({String token, SharafUserModel? user, bool needsOnboarding})>
  verifyOtp(String phone, String code);
  Future<SharafUserModel> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  });
  Future<SharafUserModel?> getCachedUser();
  Future<SharafUserModel> fetchCurrentUser();
  Future<void> logout();
  Future<List<SharafIssueModel>> getStrategicIssues();
  Future<List<SharafNoticeModel>> getNotices();
  Future<Map<String, dynamic>> getGamificationOverview();
  Future<Map<String, dynamic>> getHomeOverview();
  Future<List<Map<String, dynamic>>> getEvents({String? issueId});

  // Issues & Invitations
  Future<
    ({
      SharafIssueModel issue,
      List<SharafWorkgroupModel> workgroups,
      List<SharafInvitationModel> invitations,
      String? userJoinStatus,
    })
  >
  getIssueDetail(String issueId);

  Future<void> applyToIssue(
    String issueId, {
    int? invitationId,
    bool claimedTask = false,
  });
  Future<void> respondInvitation(int invitationId, String action);

  // Records & Workspace
  Future<SharafRecordModel> createRecord({
    required String issueId,
    required String kind,
    required String title,
    required Map<String, dynamic> fields,
    String visibility = 'group_only',
    String status = 'submitted',
  });

  Future<SharafRecordModel> updateRecord(
    String recordId, {
    required String title,
    required Map<String, dynamic> fields,
    String? changeSummary,
    String? visibility,
    String? status,
  });

  Future<List<SharafRecordModel>> getMyRecords();
  Future<SharafRecordModel> getRecordDetail(String recordId);
  Future<Map<String, dynamic>> getWorkspaceOverview(String issueId);
  Future<List<Map<String, dynamic>>> getWorkspaceMessages(String issueId);
  Future<Map<String, dynamic>> sendWorkspaceMessage(
    String issueId,
    String message,
  );

  // Specialized Studios: Education (Phase 20)
  Future<Map<String, dynamic>> getCurrentMission();
  Future<Map<String, dynamic>> progressMission(
    int stage, {
    Map<String, dynamic>? data,
  });
  Future<Map<String, dynamic>> getStudentTasks();
  Future<Map<String, dynamic>> claimStudentTask(int taskId);

  // Specialized Studios: Civic & Media (Phase 20 & 21)
  Future<List<Map<String, dynamic>>> getFieldBoard({String? province});
  Future<void> submitFieldReport({
    required String province,
    required String location,
    required String description,
    required bool isAnonymous,
    List<String>? tags,
  });
  Future<Map<String, dynamic>> getPresskit(String issueId);
  Future<void> submitMediaInquiry(
    String issueId,
    String questions, {
    String? targetMinistry,
  });

  // Specialized Studios: Parliament Pipeline (Phase 21)
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId);
  Future<Map<String, dynamic>> submitMpInquiry(
    String packetId,
    String questionText,
  );

  // Specialized Studios: AI Policy Assistant (Phase 22)
  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  });
  Future<List<Map<String, dynamic>>> getSavedAiDrafts();
  Future<void> deleteSavedAiDraft(int draftId);

  // Multi-Perspective Profile (Phase 23)
  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer});
  Future<void> updatePrivacy(Map<String, bool> settings);
  Future<Map<String, dynamic>> addPortfolioWork({
    required String title,
    String? workType,
    String? summary,
    String? result,
    String? roleContribution,
    String? url,
    String audience = 'all',
  });
  Future<Map<String, dynamic>> addPost({
    required String title,
    required String body,
    String format = 'یادداشت',
    String audience = 'all',
  });

  // Gamification Quests (Phase 24)
  Future<Map<String, dynamic>> claimQuest(String questId);

  // Admin & Physical File Management
  Future<List<Map<String, dynamic>>> searchUsers({String? query});
  Future<void> promoteUserRole(int userId, String roleId);
  Future<String> uploadFile(List<int> bytes, String filename);
  String getDigestPdfUrl(String issueId);

  // Workgroup Management (P1.1 - P1.4)
  Future<List<SharafWorkgroupModel>> getWorkgroups();
  Future<SharafWorkgroupModel> getWorkgroupDetail(int workgroupId);
  Future<SharafWorkgroupModel> updateWorkgroup(
    int workgroupId, {
    String? nameFa,
    String? targetRole,
  });
  Future<SharafWorkgroupModel> archiveWorkgroup(int workgroupId);
  Future<SharafWorkgroupModel> reactivateWorkgroup(int workgroupId);

  Future<SharafWorkgroupApplicationModel> applyToWorkgroup(
    int workgroupId, {
    String? message,
  });
  Future<List<SharafWorkgroupApplicationModel>> getMyWorkgroupApplications();
  Future<List<SharafWorkgroupApplicationModel>> getWorkgroupApplications(
    int workgroupId, {
    String status = 'pending',
  });
  Future<SharafWorkgroupApplicationModel> getWorkgroupApplicationDetail(
    int applicationId,
  );
  Future<SharafWorkgroupApplicationModel> cancelWorkgroupApplication(
    int applicationId,
  );
  Future<Map<String, dynamic>> approveWorkgroupApplication(int applicationId);
  Future<SharafWorkgroupApplicationModel> rejectWorkgroupApplication(
    int applicationId, {
    String? rejectionReason,
  });

  Future<SharafWorkgroupInvitationModel> createWorkgroupInvitation(
    int workgroupId, {
    required int targetUserId,
    String targetRole = 'member',
    String? message,
    int expiresInDays = 7,
  });
  Future<List<SharafWorkgroupInvitationModel>> getWorkgroupInvitations(
    int workgroupId, {
    String status = 'pending',
  });
  Future<List<SharafWorkgroupInvitationModel>> getMyWorkgroupInvitations({
    String? status,
  });
  Future<SharafWorkgroupInvitationModel> getWorkgroupInvitationDetail(
    int invitationId,
  );
  Future<Map<String, dynamic>> acceptWorkgroupInvitation(int invitationId);
  Future<SharafWorkgroupInvitationModel> declineWorkgroupInvitation(
    int invitationId,
  );
  Future<SharafWorkgroupInvitationModel> revokeWorkgroupInvitation(
    int invitationId,
  );

  Future<List<SharafWorkgroupMemberModel>> getWorkgroupMembers(
    int workgroupId, {
    String status = 'active',
    int page = 1,
    int limit = 20,
  });
  Future<SharafWorkgroupMemberModel> getWorkgroupMemberDetail(
    int workgroupId,
    int userId,
  );
  Future<SharafWorkgroupMemberModel> changeWorkgroupMemberRole(
    int workgroupId,
    int userId,
    String role,
  );
  Future<SharafWorkgroupMemberModel> suspendWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  });
  Future<SharafWorkgroupMemberModel> restoreWorkgroupMember(
    int workgroupId,
    int userId,
  );
  Future<void> removeWorkgroupMember(
    int workgroupId,
    int userId, {
    String? reason,
  });
  Future<void> leaveWorkgroup(int workgroupId);
  Future<SharafWorkgroupModel> transferWorkgroupLeadership(
    int workgroupId,
    int targetUserId,
  );
  Future<List<SharafWorkgroupActivityModel>> getWorkgroupActivity(
    int workgroupId, {
    String? eventType,
    int page = 1,
    int limit = 20,
  });
}
