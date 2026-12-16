import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';

class MockSection7Repository extends Fake implements SharafRepository {
  final List<SharafRecordModel> records = [];

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<({String token, SharafUserModel? user, bool needsOnboarding})> verifyOtp(String phone, String code) async {
    return (token: 'token', user: null, needsOnboarding: true);
  }

  @override
  Future<SharafUserModel> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    return SharafUserModel(id: 1, phone: '09123456789', roleId: roleId, fullName: fullName);
  }

  @override
  Future<SharafUserModel?> getCachedUser() async => null;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    return const SharafUserModel(id: 1, phone: '09123456789', roleId: 'specialist', fullName: 'تست');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async {
    return const [
      SharafIssueModel(id: 'water', titleFa: 'حکمرانی آب', commissionName: 'کمیسیون کشاورزی'),
    ];
  }

  @override
  Future<List<SharafNoticeModel>> getNotices() async => [];

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async => {};

  @override
  Future<({
    SharafIssueModel issue,
    List<SharafWorkgroupModel> workgroups,
    List<SharafInvitationModel> invitations,
    String? userJoinStatus,
  })> getIssueDetail(String issueId) async {
    return (
      issue: const SharafIssueModel(id: 'water', titleFa: 'حکمرانی آب', commissionName: 'کشاورزی'),
      workgroups: [
        const SharafWorkgroupModel(id: 1, issueId: 'water', nameFa: 'کارگروه فرونشست', leadName: 'دکتر علوی'),
      ],
      invitations: [
        const SharafInvitationModel(
          id: 10,
          issueId: 'water',
          targetRoleId: 'specialist',
          titleFa: 'دعوت به حل مسئله فرونشست',
          taskDescriptionFa: 'شرح مأموریت',
          requiredSkills: 'هیدرولوژی',
        ),
      ],
      userJoinStatus: 'none',
    );
  }

  @override
  Future<void> applyToIssue(String issueId, {int? invitationId, bool claimedTask = false}) async {}

  @override
  Future<void> respondInvitation(int invitationId, String action) async {}

  @override
  Future<SharafRecordModel> createRecord({
    required String issueId,
    required String kind,
    required String title,
    required Map<String, dynamic> fields,
    String visibility = 'group_only',
    String status = 'submitted',
  }) async {
    final normalizedStatus =
        (status == 'draft' || visibility == 'draft') ? 'draft' : status;
    final normalizedVisibility =
        visibility == 'draft' ? 'group_only' : visibility;
    final rec = SharafRecordModel(
      id: 'rec_101',
      userId: 1,
      issueId: issueId,
      kind: kind,
      title: title,
      fieldsData: fields,
      version: 1,
      status: normalizedStatus,
      visibility: normalizedVisibility,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    records.add(rec);
    return rec;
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
    final updated = SharafRecordModel(
      id: recordId,
      userId: 1,
      issueId: 'water',
      kind: 'research',
      title: title,
      fieldsData: fields,
      visibility: visibility == 'draft' ? 'group_only' : (visibility ?? 'group_only'),
      version: 2,
      status: status == 'draft' || visibility == 'draft' ? 'draft' : (status ?? 'submitted'),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      versions: [
        SharafVersionItem(
          versionNumber: 1,
          title: 'نگارش اول',
          createdAt: DateTime.now(),
        ),
        SharafVersionItem(
          versionNumber: 2,
          title: title,
          changeSummary: changeSummary,
          createdAt: DateTime.now(),
        ),
      ],
    );
    return updated;
  }

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => records;

  @override
  Future<SharafRecordModel> getRecordDetail(String recordId) async {
    return records.firstWhere((r) => r.id == recordId);
  }

  @override
  Future<Map<String, dynamic>> getWorkspaceOverview(String issueId) async => {};

  @override
  Future<List<Map<String, dynamic>>> getWorkspaceMessages(String issueId) async => [];

  @override
  Future<Map<String, dynamic>> sendWorkspaceMessage(String issueId, String message) async => {};

  @override
  Future<Map<String, dynamic>> getCurrentMission() async => {};

  @override
  Future<Map<String, dynamic>> progressMission(int stage, {Map<String, dynamic>? data}) async => {};

  @override
  Future<Map<String, dynamic>> getStudentTasks() async => {'tasks': [], 'impact_score': 0};

  @override
  Future<Map<String, dynamic>> claimStudentTask(int taskId) async => {};

  @override
  Future<List<Map<String, dynamic>>> getFieldBoard({String? province}) async => [];

  @override
  Future<void> submitFieldReport({
    required String province,
    required String location,
    required String description,
    required bool isAnonymous,
    List<String>? tags,
  }) async {}

  @override
  Future<Map<String, dynamic>> getPresskit(String issueId) async => {};

  @override
  Future<void> submitMediaInquiry(String issueId, String questions, {String? targetMinistry}) async {}

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async => {};

  @override
  Future<Map<String, dynamic>> submitMpInquiry(String packetId, String questionText) async => {};

  @override
  Future<String> askAi(String prompt) async => 'تحلیل هوش مصنوعی برای تست';

  @override
  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async => {};

  @override
  Future<List<Map<String, dynamic>>> getSavedAiDrafts() async => [];

  @override
  Future<void> deleteSavedAiDraft(int draftId) async {}

  @override
  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer}) async => {};

  @override
  Future<void> updatePrivacy(Map<String, bool> settings) async {}

  @override
  Future<Map<String, dynamic>> addPortfolioWork({
    required String title,
    String? workType,
    String? summary,
    String? result,
    String? roleContribution,
    String? url,
    String audience = 'all',
  }) async => {};

  @override
  Future<Map<String, dynamic>> addPost({
    required String title,
    required String body,
    String format = 'یادداشت',
    String audience = 'all',
  }) async => {};

  @override
  Future<Map<String, dynamic>> claimQuest(String questId) async => {};

  @override
  Future<List<Map<String, dynamic>>> searchUsers({String? query}) async => [];

  @override
  Future<void> promoteUserRole(int userId, String roleId) async {}

  @override
  Future<String> uploadFile(List<int> bytes, String filename) async => 'https://example.com/$filename';

  @override
  Future<Map<String, dynamic>> getHomeOverview() async => {};

  @override
  Future<List<Map<String, dynamic>>> getEvents({String? issueId}) async => [];

  @override
  String getDigestPdfUrl(String issueId) => 'https://example.com/digest/$issueId.pdf';
}

void main() {
  group('Parlink Sharaf Section 7 Tests (Issues, Forms & Workspace)', () {
    test('1. SharafWorkgroupModel & SharafInvitationModel parse correctly', () {
      final wgJson = {
        'id': 5,
        'issue_id': 'water',
        'name_fa': 'کارگروه مهار فرونشست دشت‌های مرکزی',
        'lead_name': 'دکتر اکبری',
        'target_role': 'specialist',
        'status': 'active',
      };
      final wg = SharafWorkgroupModel.fromJson(wgJson);
      expect(wg.id, equals(5));
      expect(wg.nameFa, equals('کارگروه مهار فرونشست دشت‌های مرکزی'));
      expect(wg.leadName, equals('دکتر اکبری'));

      final invJson = {
        'id': 12,
        'issue_id': 'water',
        'issue_title_fa': 'حکمرانی آب',
        'target_role_id': 'university_prof',
        'title_fa': 'دعوت‌نامه رسمی تدوین الحاقیه قانون توزیع آب',
        'task_description_fa': 'شرح وظایف کارشناس',
        'required_skills': 'حقوق آب و هیدرولوژی',
        'status': 'open',
      };
      final inv = SharafInvitationModel.fromJson(invJson);
      expect(inv.id, equals(12));
      expect(inv.targetRoleId, equals('university_prof'));
      expect(inv.requiredSkills, equals('حقوق آب و هیدرولوژی'));
    });

    test('2. SharafRecordModel parses versions, feedbacks and status flags', () {
      final json = {
        'id': 'rec_water_99',
        'user_id': 25,
        'issue_id': 'water',
        'issue_title': 'حکمرانی آب',
        'kind': 'research',
        'title': 'راهکارهای نوین احیای سفره‌های زیرزمینی',
        'version': 2,
        'status': 'revise_requested',
        'visibility': 'group_only',
        'fields_data': {
          'methodology': 'مدل‌سازی هیدرودینامیکی',
          'key_evidence': 'افت سالانه ۲ متری سطح آب',
        },
        'created_at': '2026-11-18T10:00:00Z',
        'updated_at': '2026-11-18T11:00:00Z',
        'feedbacks': [
          {
            'id': 1,
            'reviewer_role': 'دبیر کارگروه آب',
            'decision': 'revision_requested',
            'feedback_text': 'لطفاً داده‌های سنسورهای راداری دشت مهیار را اضافه فرمایید.',
            'created_at': '2026-11-18T10:30:00Z',
          }
        ],
        'versions': [
          {
            'version_number': 1,
            'title': 'نگارش اولیه',
            'change_summary': 'ثبت نسخه اول',
            'created_at': '2026-11-18T10:00:00Z',
          },
          {
            'version_number': 2,
            'title': 'راهکارهای نوین احیای سفره‌های زیرزمینی',
            'change_summary': 'اعمال اصلاحات داده‌های راداری',
            'created_at': '2026-11-18T11:00:00Z',
          }
        ],
      };

      final rec = SharafRecordModel.fromJson(json);
      expect(rec.id, equals('rec_water_99'));
      expect(rec.version, equals(2));
      expect(rec.isReviseRequested, isTrue);
      expect(rec.isApproved, isFalse);
      expect(rec.isPacketReady, isFalse);
      expect(rec.feedbacks.length, equals(1));
      expect(rec.feedbacks.first.decision, equals('revision_requested'));
      expect(rec.versions.length, equals(2));
    });

    test('3. Issue detail and application flow works through repository', () async {
      final repo = MockSection7Repository();
      final detail = await repo.getIssueDetail('water');
      expect(detail.issue.id, equals('water'));
      expect(detail.workgroups.length, equals(1));
      expect(detail.invitations.length, equals(1));

      // Apply to issue
      await repo.applyToIssue('water');
      await repo.respondInvitation(10, 'accepted');
    });

    test('4. Record creation and revision flow updates version number and tracks history', () async {
      final repo = MockSection7Repository();

      // 1. Create initial record
      final created = await repo.createRecord(
        issueId: 'water',
        kind: 'research',
        title: 'طرح تخصصی مهار فرونشست دشت‌های بحرانی',
        fields: {
          'methodology': 'تداخل‌سنجی راداری InSAR',
          'key_evidence': 'نشست سالانه ۱۶ سانتی‌متر',
          'policy_recommendation': 'اصلاح قانون توزیع عادلانه آب',
        },
      );
      expect(created.id, equals('rec_101'));
      expect(created.version, equals(1));
      expect(created.status, equals('submitted'));

      // 2. Submit revision
      final revised = await repo.updateRecord(
        'rec_101',
        title: 'طرح تخصصی مهار فرونشست دشت‌های بحرانی (ویرایش دوم)',
        fields: {
          'methodology': 'تداخل‌سنجی راداری InSAR و پایش میدانی راه‌آهن',
          'key_evidence': 'نشست سالانه ۱۶ سانتی‌متر و تهدید ریل',
          'policy_recommendation': 'اصلاح ماده ۳ قانون توزیع عادلانه آب',
        },
        changeSummary: 'افزودن مستندات خطوط ریلی به درخواست دبیر کارگروه',
      );

      expect(revised.version, equals(2));
      expect(revised.versions.length, equals(2));
      expect(revised.versions.last.changeSummary, contains('خطوط ریلی'));
    });
  });
}
