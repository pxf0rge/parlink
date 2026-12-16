import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_badge_shelf_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_impact_score_pill.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_portfolio_item_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_post_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_perspective_switch.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_profile_screen.dart';

class Section9FakeRepository extends Fake implements SharafRepository {
  bool workAdded = false;
  bool postAdded = false;
  bool privacyUpdated = false;
  bool questClaimed = false;

  final List<Map<String, dynamic>> allWorks = [
    {
      'id': 1,
      'title': 'سامانه پایش هوشمند مصرف آب صنعتی',
      'work_type': 'طرح صنعتی',
      'summary': 'استقرار حسگرهای بی‌سیم در خط تولید فولاد مبارکه',
      'result': 'صرفه‌جویی ۲۵ درصدی مصرف آب تجدیدپذیر',
      'role_contribution': 'طراح ارشد سیستم',
      'audience': 'all',
    },
    {
      'id': 2,
      'title': 'گزارش محرمانه ارزیابی مخزن آبخوان',
      'work_type': 'گزارش تحلیلی',
      'summary': 'تحلیل ریسک فرونشست زیرساخت‌های حیاتی',
      'result': 'شناسایی ۶ زون پرخطر بحرانی',
      'role_contribution': 'پژوهشگر ارشد',
      'audience': 'rep', // Restricted to rep & owner
    },
  ];

  final List<Map<String, dynamic>> allPosts = [
    {
      'id': 10,
      'title': 'ضرورت بازنگری در ماده ۳۶ قانون برنامه هفتم',
      'format': 'نقد سیاستی',
      'body': 'الزام صنایع به جایگزینی پساب به جای استفاده از منابع زیرزمینی امری فوری است.',
      'audience': 'all',
      'likes_count': 14,
    },
    {
      'id': 11,
      'title': 'یادداشت فنی اختصاصی کمیسیون کشاورزی',
      'format': 'گزارش تحلیلی',
      'body': 'بررسی ابعاد اقتصادی و تعرفه‌ای برق چاه‌های کشاورزی.',
      'audience': 'rep', // Restricted to rep & owner
      'likes_count': 5,
    },
  ];

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<({String token, SharafUserModel? user, bool needsOnboarding})> verifyOtp(String phone, String code) async {
    return (token: 'tok', user: null, needsOnboarding: true);
  }

  @override
  Future<SharafUserModel> onboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    return SharafUserModel(id: 1, phone: '09120000000', roleId: roleId, fullName: fullName);
  }

  @override
  Future<SharafUserModel?> getCachedUser() async => null;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    return const SharafUserModel(id: 1, phone: '09120000000', roleId: 'university_prof', fullName: 'دکتر علیرضا رضایی');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => const [];

  @override
  Future<List<SharafNoticeModel>> getNotices() async => [];

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async {
    return {
      'impact_score': 160,
      'quests': [
        {'id': 'quest_profile', 'title': 'تکمیل پروفایل تخصصی', 'points': 10, 'completed': true},
        {'id': 'quest_collaboration', 'title': 'پذیرش همراهی در کارگروه', 'points': 10, 'completed': true},
        {'id': 'quest_first_record', 'title': 'ثبت اولین پیشنهاد تخصصی', 'points': 20, 'completed': true},
        {'id': 'quest_packet', 'title': 'تلفیق در بسته رسمی مجلس', 'points': 30, 'completed': false},
      ],
      'badges': [
        {'id': 'profile_complete', 'title_fa': 'پیشگام معرفی', 'points': 10, 'unlocked': true},
        {'id': 'first_contribution', 'title_fa': 'مشارکت اول', 'points': 20, 'unlocked': true},
        {'id': 'revision_master', 'title_fa': 'نگارش کارشناسی', 'points': 20, 'unlocked': false},
      ],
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
      issue: const SharafIssueModel(id: 'water', titleFa: 'آب', commissionName: 'کشاورزی'),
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
      id: '1',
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
    return SharafRecordModel(id: recordId, userId: 1, issueId: 'water', kind: 'research', title: 'تست', createdAt: DateTime.now(), updatedAt: DateTime.now());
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
  Future<void> submitFieldReport({required String province, required String location, required String description, required bool isAnonymous, List<String>? tags}) async {}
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
  Future<Map<String, dynamic>> generateAiPolicyDraft({required String issueId, required int mode, required String topic, required String text}) async => {};
  @override
  Future<List<Map<String, dynamic>>> getSavedAiDrafts() async => [];
  @override
  Future<void> deleteSavedAiDraft(int draftId) async {}

  // Multi-Perspective Profile (Phase 23)
  @override
  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer}) async {
    final v = viewer ?? 'owner';
    final filteredWorks = allWorks.where((w) {
      if (v == 'owner') return true;
      if (v == 'rep') return w['audience'] == 'all' || w['audience'] == 'rep';
      return w['audience'] == 'all' || w['audience'] == 'peer';
    }).toList();

    final filteredPosts = allPosts.where((p) {
      if (v == 'owner') return true;
      if (v == 'rep') return p['audience'] == 'all' || p['audience'] == 'rep';
      return p['audience'] == 'all' || p['audience'] == 'peer';
    }).toList();

    return {
      'perspective': v,
      'user': {
        'id': userId,
        'full_name': 'دکتر علیرضا رضایی',
        'role_id': 'university_prof',
        'organization': 'دانشگاه صنعتی شریف',
        'focus_area': 'هیدرولوژی و مدل‌سازی آبخوان',
        'impact_score': 160,
      },
      'portfolio_works': filteredWorks,
      'posts': filteredPosts,
      'contributions': [
        {'id': 101, 'title': 'راهکار احیای پساب دشت مهیار', 'status': 'packet_ready'}
      ],
      'badges': [
        {'id': 'profile_complete', 'title_fa': 'پیشگام معرفی', 'points': 10, 'unlocked': true},
        {'id': 'first_contribution', 'title_fa': 'مشارکت اول', 'points': 20, 'unlocked': true},
      ],
    };
  }

  @override
  Future<void> updatePrivacy(Map<String, bool> settings) async {
    privacyUpdated = true;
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
    workAdded = true;
    final newWork = {
      'id': allWorks.length + 1,
      'title': title,
      'work_type': workType ?? 'پروژه',
      'summary': summary ?? '',
      'result': result ?? '',
      'role_contribution': roleContribution ?? '',
      'url': url,
      'audience': audience,
    };
    allWorks.add(newWork);
    return {'success': true, 'work_id': newWork['id']};
  }

  @override
  Future<Map<String, dynamic>> addPost({
    required String title,
    required String body,
    String format = 'یادداشت',
    String audience = 'all',
  }) async {
    postAdded = true;
    final newPost = {
      'id': allPosts.length + 1,
      'title': title,
      'format': format,
      'body': body,
      'audience': audience,
      'likes_count': 0,
    };
    allPosts.add(newPost);
    return {'success': true, 'post_id': newPost['id']};
  }

  @override
  Future<Map<String, dynamic>> claimQuest(String questId) async {
    questClaimed = true;
    return {'success': true, 'quest_id': questId, 'awarded_points': 10};
  }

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
  group('Parlink Sharaf Section 9 Tests (Profile, Gamification & QA E2E)', () {
    testWidgets('1. SharafProfilePerspectiveSwitch toggles perspectives', (tester) async {
      String perspective = 'owner';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SharafProfilePerspectiveSwitch(
                  currentPerspective: perspective,
                  onPerspectiveChanged: (p) => setState(() => perspective = p),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('دیدگاه من (مالک)'), findsOneWidget);
      expect(find.text('دیدگاه نماینده مجلس'), findsOneWidget);
      expect(find.text('دیدگاه عضو شبکه (همتا)'), findsOneWidget);

      await tester.tap(find.text('دیدگاه نماینده مجلس'));
      await tester.pump();
      expect(perspective, equals('rep'));

      await tester.tap(find.text('دیدگاه عضو شبکه (همتا)'));
      await tester.pump();
      expect(perspective, equals('peer'));
    });

    testWidgets('2. SharafPortfolioItemCard & SharafPostCard render audience tags', (tester) async {
      final work = {
        'title': 'طرح پساب صنعتی',
        'work_type': 'طرح صنعتی',
        'summary': 'خلاصه طرح پساب',
        'result': 'کاهش ۳۰ درصدی مصرف',
        'role_contribution': 'طراح سیستم',
        'audience': 'rep',
      };

      final post = {
        'title': 'نقد سیاست آبخوان',
        'format': 'نقد سیاستی',
        'body': 'متن تحلیل انتقادی آبخوان‌ها...',
        'audience': 'peer',
        'likes_count': 12,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SharafPortfolioItemCard(work: work),
                SharafPostCard(post: post),
              ],
            ),
          ),
        ),
      );

      expect(find.text('طرح پساب صنعتی'), findsOneWidget);
      expect(find.text('مختص نمایندگان'), findsOneWidget);
      expect(find.text('دستاورد: کاهش ۳۰ درصدی مصرف'), findsOneWidget);

      expect(find.text('نقد سیاست آبخوان'), findsOneWidget);
      expect(find.text('اعضای شبکه'), findsOneWidget);
      expect(find.text('12 پسند'), findsOneWidget);
    });

    testWidgets('3. SharafImpactScorePill & SharafQuestsDialog render and claim quests', (tester) async {
      final repo = Section9FakeRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SharafImpactScorePill(
              score: 160,
              repository: repo,
            ),
          ),
        ),
      );

      expect(find.text('160 امتیاز اثرگذاری'), findsOneWidget);

      await tester.tap(find.text('160 امتیاز اثرگذاری'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('مأموریت‌ها و ارتقای امتیاز اثرگذاری'), findsOneWidget);
      expect(find.text('تکمیل پروفایل تخصصی'), findsOneWidget);
      expect(find.text('ویترین مدال‌ها'), findsOneWidget);
    });

    testWidgets('4. SharafBadgeShelfDialog displays unlocked and locked badges', (tester) async {
      final badges = [
        {'id': 'b1', 'title_fa': 'پیشگام معرفی', 'description_fa': 'تکمیل مشخصات', 'points': 10, 'unlocked': true},
        {'id': 'b2', 'title_fa': 'اثرگذار تقنینی', 'description_fa': 'درج در بسته مجلس', 'points': 50, 'unlocked': false},
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SharafBadgeShelfDialog(badges: badges),
          ),
        ),
      );

      expect(find.text('ویترین مدال‌ها و نشان‌های افتخار شرف'), findsOneWidget);
      expect(find.text('پیشگام معرفی'), findsOneWidget);
      expect(find.text('اثرگذار تقنینی'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget);
      expect(find.text('+50'), findsOneWidget);
    });

    testWidgets('5. SharafProfileScreen renders multi-perspective profile and hides restricted items in Peer mode', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = Section9FakeRepository();
      final authUser = const SharafUserModel(
        id: 1,
        phone: '09120000000',
        roleId: 'university_prof',
        fullName: 'دکتر علیرضا رضایی',
        organization: 'دانشگاه صنعتی شریف',
        impactScore: 160,
      );

      final authCubit = SharafAuthCubit(repo);
      authCubit.emit(SharafAuthenticated(
        user: authUser,
        role: SharafRole.findById('university_prof'),
      ));

      await tester.pumpWidget(
        BlocProvider.value(
          value: authCubit,
          child: MaterialApp(
            home: SharafProfileScreen(
              repository: repo,
              targetUserId: 1,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('دکتر علیرضا رضایی'), findsOneWidget);
      expect(find.text('دانشگاه صنعتی شریف'), findsOneWidget);
      expect(find.text('افزودن نمونه‌کار'), findsOneWidget);
      expect(find.text('انتشار یادداشت'), findsOneWidget);

      // In owner mode: both works are visible
      expect(find.text('سامانه پایش هوشمند مصرف آب صنعتی'), findsOneWidget);
      expect(find.text('گزارش محرمانه ارزیابی مخزن آبخوان'), findsOneWidget);

      // Switch perspective to 'peer'
      await tester.tap(find.text('دیدگاه عضو شبکه (همتا)'));
      await tester.pumpAndSettle();

      // In peer mode: restricted work ('rep' audience) MUST disappear!
      expect(find.text('سامانه پایش هوشمند مصرف آب صنعتی'), findsOneWidget);
      expect(find.text('گزارش محرمانه ارزیابی مخزن آبخوان'), findsNothing);

      // Action buttons should also be hidden in peer mode
      expect(find.text('افزودن نمونه‌کار'), findsNothing);
      expect(find.text('انتشار یادداشت'), findsNothing);
    });
  });
}
