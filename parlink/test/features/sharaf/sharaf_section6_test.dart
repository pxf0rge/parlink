import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/sharaf_routes.dart';

class FakeSharafRepository extends Fake implements SharafRepository {
  SharafUserModel? fakeUser;

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<({String token, SharafUserModel? user, bool needsOnboarding})> verifyOtp(
    String phone,
    String code,
  ) async {
    return (token: 'fake_jwt_token', user: fakeUser, needsOnboarding: fakeUser == null);
  }

  @override
  Future<SharafUserModel> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    fakeUser = SharafUserModel(
      id: 101,
      phone: '09123456789',
      roleId: roleId,
      fullName: fullName,
      organization: organization,
      title: title,
      expertiseArea: expertiseArea,
      impactScore: 10,
    );
    return fakeUser!;
  }

  @override
  Future<SharafUserModel?> getCachedUser() async => fakeUser;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    if (fakeUser == null) throw Exception('No user');
    return fakeUser!;
  }

  @override
  Future<void> logout() async {
    fakeUser = null;
  }

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async {
    return const [
      SharafIssueModel(
        id: 'water',
        titleFa: 'حکمرانی آب و مهار فرونشست',
        commissionName: 'کمیسیون کشاورزی و آب',
      ),
    ];
  }

  @override
  Future<List<SharafNoticeModel>> getNotices() async {
    return [
      SharafNoticeModel(
        id: '1',
        title: 'دعوت به کارگروه آب',
        body: 'دعوت‌نامه رسمی',
        type: 'invitation',
        createdAt: DateTime.now(),
      ),
    ];
  }

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async {
    return {
      'impact_score': 25,
      'quests': [
        {'id': 'q1', 'title': 'تکمیل پروفایل', 'completed': true, 'claimed': false, 'points': 10}
      ]
    };
  }

  @override
  Future<({
    SharafIssueModel issue,
    List<SharafWorkgroupModel> workgroups,
    List<SharafInvitationModel> invitations,
    String? userJoinStatus,
  })> getIssueDetail(String issueId) async {
    return (
      issue: const SharafIssueModel(id: 'water', titleFa: 'حکمرانی آب', commissionName: 'کشاورزی'),
      workgroups: <SharafWorkgroupModel>[],
      invitations: <SharafInvitationModel>[],
      userJoinStatus: null,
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
    return SharafRecordModel(
      id: 'rec_1',
      userId: 1,
      issueId: issueId,
      kind: kind,
      title: title,
      visibility: visibility == 'draft' ? 'group_only' : visibility,
      status: status == 'draft' || visibility == 'draft' ? 'draft' : status,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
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
    return SharafRecordModel(
      id: recordId,
      userId: 1,
      issueId: 'water',
      kind: 'research',
      title: title,
      visibility: visibility == 'draft' ? 'group_only' : (visibility ?? 'group_only'),
      status: status == 'draft' || visibility == 'draft' ? 'draft' : (status ?? 'submitted'),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => [];

  @override
  Future<SharafRecordModel> getRecordDetail(String recordId) async {
    return SharafRecordModel(
      id: recordId,
      userId: 1,
      issueId: 'water',
      kind: 'research',
      title: 'تست',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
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
  group('Parlink Sharaf Section 6 Tests', () {
    test('1. Official Roles specification contains exactly 7 distinct roles', () {
      expect(SharafRole.officialRoles.length, equals(7));
      final roleIds = SharafRole.officialRoles.map((r) => r.id).toSet();
      expect(roleIds.contains('university_prof'), isTrue);
      expect(roleIds.contains('specialist'), isTrue);
      expect(roleIds.contains('young_innovator'), isTrue);
      expect(roleIds.contains('civic_lead'), isTrue);
      expect(roleIds.contains('press_rep'), isTrue);
      expect(roleIds.contains('student'), isTrue);
      expect(roleIds.contains('mp_rep'), isTrue);
    });

    test('2. SharafUserModel correctly parses from and serializes to JSON', () {
      final json = {
        'id': 42,
        'phone': '09121112233',
        'role_id': 'specialist',
        'full_name': 'مهندس علیرضا رضایی',
        'organization': 'شرکت مهندسی آب و فاضلاب',
        'title': 'مدیر پروژه منابع آب',
        'expertise_area': 'سدهای خاکی و هیدرولوژی',
        'impact_score': 55,
        'is_active': 1,
        'is_coordinator': 0,
      };

      final model = SharafUserModel.fromJson(json);
      expect(model.id, equals(42));
      expect(model.fullName, equals('مهندس علیرضا رضایی'));
      expect(model.roleId, equals('specialist'));
      expect(model.impactScore, equals(55));
      expect(model.isActive, isTrue);
      expect(model.isCoordinator, isFalse);

      final out = model.toJson();
      expect(out['full_name'], equals('مهندس علیرضا رضایی'));
      expect(out['role_id'], equals('specialist'));
    });

    test('3. SharafIssueModel correctly parses from JSON', () {
      final json = {
        'id': 'water',
        'title_fa': 'حکمرانی آب و بحران فرونشست',
        'commission_name': 'کمیسیون کشاورزی، آب و منابع طبیعی',
        'summary_fa': 'خلاصه مسئله',
        'is_active': 1,
        'workgroups_count': 3,
        'records_count': 12,
      };

      final issue = SharafIssueModel.fromJson(json);
      expect(issue.id, equals('water'));
      expect(issue.titleFa, equals('حکمرانی آب و بحران فرونشست'));
      expect(issue.workgroupsCount, equals(3));
      expect(issue.recordsCount, equals(12));
    });

    test('4. SharafAuthCubit handles role selection, login and onboarding flow', () async {
      final repo = FakeSharafRepository();
      final cubit = SharafAuthCubit(repo);

      expect(cubit.state, isA<SharafAuthInitial>());

      cubit.selectRole('university_prof');
      expect(cubit.state, isA<SharafUnauthenticated>());
      expect((cubit.state as SharafUnauthenticated).preselectedRoleId, equals('university_prof'));

      await cubit.sendOtp('09123456789', roleId: 'university_prof');
      expect(cubit.state, isA<SharafAuthOtpSent>());

      await cubit.verifyOtp('09123456789', '12345', roleId: 'university_prof');
      expect(cubit.state, isA<SharafAuthNeedsOnboarding>());

      await cubit.completeOnboard(
        fullName: 'دکتر محمد حسینی',
        roleId: 'university_prof',
        organization: 'دانشگاه صنعتی شریف',
        title: 'استاد تمام دانشکده عمران',
        expertiseArea: 'هیدرولوژی محاسباتی',
      );

      expect(cubit.state, isA<SharafAuthenticated>());
      final authState = cubit.state as SharafAuthenticated;
      expect(authState.user.fullName, equals('دکتر محمد حسینی'));
      expect(authState.role.id, equals('university_prof'));

      await cubit.logout();
      expect(cubit.state, isA<SharafUnauthenticated>());
    });

    test('5. SharafHomeCubit loads real dashboard notices, issues and gamification', () async {
      final repo = FakeSharafRepository();
      final cubit = SharafHomeCubit(repo);

      expect(cubit.state.currentTab, equals(0));

      await cubit.loadDashboardData();
      expect(cubit.state.notices.length, equals(1));
      expect(cubit.state.issues.length, equals(1));
      expect(cubit.state.gamification['impact_score'], equals(25));

      cubit.setTab(2);
      expect(cubit.state.currentTab, equals(2));
    });

    test('6. SharafRoutes contains the 3 canonical entry points', () {
      final routes = SharafRoutes.routes;
      expect(routes.containsKey('/sharaf'), isTrue);
      expect(routes.containsKey('/sharaf/roles'), isTrue);
      expect(routes.containsKey('/sharaf/home'), isTrue);
    });
  });
}
