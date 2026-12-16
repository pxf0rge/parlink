import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_ai_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_ai_mode_selector.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_ai_result_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_mission_step_indicator.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_packet_status_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_parliament_pipeline_diagram.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';

class Section8FakeRepository extends Fake implements SharafRepository {
  bool submitMediaInquiryCalled = false;
  bool submitMpInquiryCalled = false;
  bool generateAiDraftCalled = false;
  String? lastMediaInquiryIssueId;
  String? lastMediaInquiryQuestions;
  String? lastMediaInquiryMinistry;
  String? lastMpPacketId;
  String? lastMpQuestion;
  List<SharafIssueModel> issuesOverride = const [];
  String currentUserRoleId = 'specialist';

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
    return SharafUserModel(id: 1, phone: '09120000000', roleId: roleId, fullName: fullName);
  }

  @override
  Future<SharafUserModel?> getCachedUser() async => null;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    return SharafUserModel(id: 1, phone: '09120000000', roleId: currentUserRoleId, fullName: 'کاربر تست');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => issuesOverride;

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
      title: 'پیشنهاد',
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
  Future<Map<String, dynamic>> getCurrentMission() async {
    return {
      'has_active_mission': true,
      'mission': {
        'id': 'm1',
        'title': 'مأموریت سفیران آب دشت مهیار',
        'current_step': 2,
        'total_steps': 4,
        'description': 'شناسایی و ثبت نقاط نشت آب و فرونشست زمین در مدارس',
      }
    };
  }

  @override
  Future<Map<String, dynamic>> progressMission(int stage, {Map<String, dynamic>? data}) async {
    return {'success': true, 'current_step': stage + 1};
  }

  @override
  Future<Map<String, dynamic>> getStudentTasks() async => {'tasks': [], 'impact_score': 0};

  @override
  Future<Map<String, dynamic>> claimStudentTask(int taskId) async {
    return {'success': true, 'task_id': taskId, 'status': 'claimed'};
  }

  @override
  Future<List<Map<String, dynamic>>> getFieldBoard({String? province}) async {
    return [
      {
        'id': 101,
        'province': 'اصفهان',
        'location': 'دشت برخوار',
        'description': 'شکاف عمیق فرونشست در نزدیکی خط آهن و مدارس روستایی',
        'is_anonymous': true,
        'created_at': '1403/09/01',
      }
    ];
  }

  @override
  Future<void> submitFieldReport({
    required String province,
    required String location,
    required String description,
    required bool isAnonymous,
    List<String>? tags,
  }) async {}

  @override
  Future<Map<String, dynamic>> getPresskit(String issueId) async {
    if (issueId == 'access') {
      return {
        'issue': {
          'id': 'access',
          'title': 'دسترسی بهتر به فضاهای عمومی',
          'title_fa': 'دسترسی بهتر به فضاهای عمومی',
          'commission_name': 'کمیسیون شوراها و امور داخلی کشور',
        },
        'background_summary': 'بسته رسانه‌ای عدالت فضایی و مناسب‌سازی معابر شهری.',
        'verified_statistics': [
          {'label': 'نقاط نیازمند اصلاح در معابر', 'value': '۶۴ درصد'},
        ],
        'parliament_hearing': null,
        'key_controversy_points': ['تضمین ردیف بودجه مستقل مناسب‌سازی'],
        'network_summary': {'total_records': 4, 'approved_records': 2, 'collaborators_count': 3},
        'downloadable_digest_url': '/api/sharaf/parliament/digest/access.pdf',
      };
    }
    return {
      'issue': {
        'id': 'water',
        'title': 'بحران فرونشست زمین و احیای زاینده‌رود',
        'title_fa': 'بحران فرونشست زمین و احیای زاینده‌رود',
        'commission_name': 'کمیسیون کشاورزی، آب و منابع طبیعی',
        'description_fa': 'توضیحات بسته مطبوعاتی',
      },
      'background_summary': 'بسته سیاستی رسانه‌ای تهیه شده توسط دبیرخانه شبکه راهبردی فرهیختگان مجلس پیرامون چالش‌های کلان آب.',
      'verified_statistics': [
        {'label': 'نرخ فرونشست سالانه دشت اصفهان-برخوار', 'value': '۱۸ سانتی‌متر'},
        {'label': 'کسری مخزن تجمعی آبخوان‌های کشور', 'value': '۱۴۳ میلیارد مترمکعب'},
      ],
      'parliament_hearing': {
        'session_date': '۱۴۰۳/۰۹/۱۰',
        'topic': 'استماع گزارش کارشناسی وضعیت فرونشست و ابنیه تاریخی اصفهان',
        'invited': 'وزیر نیرو، رئیس سازمان زمین‌شناسی، اساتید دانشگاه تهران',
      },
      'key_controversy_points': [
        'اختلاف نظر وزارت نیرو و کشاورزی پیرامون نحوه و سرعت کاهش سطح زیرکشت سنتی',
      ],
      'network_summary': {'total_records': 14, 'approved_records': 6, 'collaborators_count': 8},
      'downloadable_digest_url': '/api/sharaf/parliament/digest/water.pdf',
    };
  }

  @override
  Future<void> submitMediaInquiry(String issueId, String questions, {String? targetMinistry}) async {
    submitMediaInquiryCalled = true;
    lastMediaInquiryIssueId = issueId;
    lastMediaInquiryQuestions = questions;
    lastMediaInquiryMinistry = targetMinistry;
  }

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async {
    return {
      'issue_id': 'water',
      'issue_title': 'بحران فرونشست زمین و احیای زاینده‌رود',
      'steps': [
        {'step': 1, 'title': 'مشارکت‌های ثبت‌شده نخبگان و متخصصان', 'status': 'completed'},
        {'step': 2, 'title': 'داوری و ارزیابی کارگروه‌های تخصصی', 'status': 'completed'},
        {'step': 3, 'title': 'تلفیق بسته سیاستی توسط دبیرخانه شبکه', 'status': 'in_progress'},
        {'step': 4, 'title': 'ارزیابی دفتر نماینده و کمیسیون مجلس', 'status': 'waiting'},
        {'step': 5, 'title': 'ابلاغ بازخورد کمیسیون و اعلام اثرگذاری', 'status': 'waiting'},
      ],
      'approved_records': [
        {
          'id': 'rec_app_1',
          'title': 'پیشنهاد اولویت‌بندی منابع آب کشاورزی',
          'kind': 'policy',
          'status': 'approved',
          'author_org': 'دانشگاه صنعتی اصفهان',
        },
      ],
      'packet': {
        'id': 1,
        'packet_ref': 'p-water-1403-q4',
        'title_fa': 'بسته جامع مهار فرونشست دشت‌های مرکزی ایران',
        'summary_fa': 'تلفیق ۱۲ راهکار تخصصی اساتید دانشگاه و متخصصان شرف',
        'mp_question_text': 'برآورد مالی و جدول زمانی فاز اول احیای آبخوان چگونه است؟',
      },
      'records_summary': {
        'total_submitted': 14,
        'total_approved': 6,
      },
      'digest_pdf_url': '/api/sharaf/parliament/digest/water.pdf',
    };
  }

  @override
  Future<Map<String, dynamic>> submitMpInquiry(String packetId, String questionText) async {
    submitMpInquiryCalled = true;
    lastMpPacketId = packetId;
    lastMpQuestion = questionText;
    return {'status': 'question_received', 'mp_question_text': questionText};
  }

  @override
  Future<String> askAi(String prompt) async => 'تحلیل هوش مصنوعی برای تست';

  @override
  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async {
    generateAiDraftCalled = true;
    return {
      'success': true,
      'draft_id': 88,
      'mode': mode,
      'mode_name': 'صورت‌بندی مسئله',
      'result': {
        'structured_title': 'صورت‌بندی تقنینی: بازچرخانی پساب صنعتی',
        'summary': 'خلاصه تحلیل هوشمند پیرامون لزوم الزام صنایع به بازچرخانی ۱۰۰ درصدی پساب',
        'key_points': [
          'تعیین جدول زمان‌بندی الزام‌آور برای صنایع با مصرف بالای ۱۰ هزار مترمکعب',
          'تخصیص خط اعتباری و تسهیلات معافیت مالیاتی جهت احداث تصفیه‌خانه‌های تکمیلی',
        ],
        'policy_implications': 'اصلاح ماده ۳۶ قانون برنامه هفتم پیشرفت',
        'engine': 'GapGPT-4o',
      },
    };
  }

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
  group('Parlink Sharaf Section 8 Tests (Specialized Studios & Bridge)', () {
    testWidgets('1. SharafMissionStepIndicator renders correct number of steps and highlights active step', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SharafMissionStepIndicator(
              currentStage: 2,
            ),
          ),
        ),
      );

      expect(find.text('مشاهده میدانی'), findsOneWidget);
      expect(find.text('تدوین راه‌حل خلاق'), findsOneWidget);
      expect(find.text('بازخورد مربی و مدال'), findsOneWidget);
      expect(find.byType(SharafMissionStepIndicator), findsOneWidget);
    });

    testWidgets('2. SharafParliamentPipelineDiagram & SharafPacketStatusCard render pipeline nodes and packet info', (tester) async {
      final steps = [
        {'step': 1, 'title': 'مشارکت‌های ثبت‌شده نخبگان', 'status': 'completed'},
        {'step': 2, 'title': 'داوری کارگروه تخصصی', 'status': 'completed'},
        {'step': 3, 'title': 'تلفیق بسته سیاستی دبیرخانه', 'status': 'in_progress'},
        {'step': 4, 'title': 'بررسی دفتر نماینده مجلس', 'status': 'waiting'},
        {'step': 5, 'title': 'ابلاغ بازخورد و نتیجه', 'status': 'waiting'},
      ];

      final packet = {
        'packet_ref': 'p-water-1403-q4',
        'title_fa': 'بسته جامع مهار فرونشست دشت‌های مرکزی',
        'summary_fa': 'تلفیق راهکارهای تخصصی نخبگان',
        'mp_question_text': 'برآورد مالی فاز اول چیست؟',
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SharafParliamentPipelineDiagram(steps: steps),
                SharafPacketStatusCard(packet: packet),
              ],
            ),
          ),
        ),
      );

      expect(find.text('خط لوله ۵ مرحله‌ای بسته‌های سیاستی مجلس'), findsOneWidget);
      expect(find.text('مشارکت‌های ثبت‌شده نخبگان'), findsOneWidget);
      expect(find.text('بسته جامع مهار فرونشست دشت‌های مرکزی'), findsOneWidget);
      expect(find.text('کد رهگیری پارلمانی: p-water-1403-q4'), findsOneWidget);
      expect(find.text('استعلام و پرسش تکمیلی نماینده مجلس:'), findsOneWidget);
    });

    testWidgets('3. SharafPresskitScreen displays presskit data and statistics', (tester) async {
      final fakeRepo = Section8FakeRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafPresskitScreen(
            issueId: 'water',
            repository: fakeRepo,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('بسته مطبوعاتی و استعلام رسانه‌ای'), findsOneWidget);
      expect(find.text('بحران فرونشست زمین و احیای زاینده‌رود'), findsOneWidget);
      expect(find.text('آمارهای استنادی و راستی‌آزمایی‌شده'), findsOneWidget);
      expect(find.text('۱۸ سانتی‌متر'), findsOneWidget);
      expect(find.text('۱۴۳ میلیارد مترمکعب'), findsOneWidget);
      expect(find.text('طرح استعلام و پرسش از کمیسیون مجلس'), findsOneWidget);
    });

    testWidgets('4. SharafParliamentBridgeScreen displays full path-to-parliament overview', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = Section8FakeRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafParliamentBridgeScreen(
            issueId: 'water',
            repository: fakeRepo,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('خط‌سیر اثرگذاری تا صحن و کمیسیون'), findsOneWidget);
      expect(find.text('14 پیشنهاد'), findsOneWidget);
      expect(find.text('6 پیشنهاد'), findsOneWidget);
      expect(find.text('دریافت نسخه PDF خلاصه سیاستی'), findsOneWidget);
      expect(find.text('پیشنهادها و شواهد تأییدشده کارگروه'), findsOneWidget);
      expect(find.text('پیشنهاد اولویت‌بندی منابع آب کشاورزی'), findsOneWidget);
      expect(find.text('بسته سیاستی فعال ارجاع‌شده به مجلس'), findsOneWidget);
      expect(find.textContaining('برای نمایش محصول پیشنهاد شده'), findsNothing);
    });

    testWidgets('5. SharafAiModeSelector and SharafAiResultCard function properly', (tester) async {
      int selected = 0;
      bool formTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ListView(
                  children: [
                    SharafAiModeSelector(
                      selectedMode: selected,
                      onModeSelected: (m) => setState(() => selected = m),
                    ),
                    SharafAiResultCard(
                      result: const {
                        'structured_title': 'پیش‌نویس تست هوش مصنوعی',
                        'summary': 'خلاصه پیشنهاد هوشمند',
                        'key_points': ['نکته اول تقنینی', 'نکته دوم اجرایی'],
                        'policy_implications': 'اصلاح قانون آب',
                        'engine': 'GapGPT',
                      },
                      onUseInForm: () {
                        formTriggered = true;
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('صورت‌بندی مسئله'), findsOneWidget);
      expect(find.text('ساختاربندی شواهد'), findsOneWidget);
      expect(find.text('نقد و مرور سیاستی'), findsOneWidget);
      expect(find.text('پیش‌نویس تست هوش مصنوعی'), findsOneWidget);
      expect(find.text('نکته اول تقنینی'), findsOneWidget);
      expect(find.text('استفاده در فرم ثبت پیشنهاد'), findsOneWidget);

      await tester.tap(find.text('استفاده در فرم ثبت پیشنهاد'));
      await tester.pump();
      expect(formTriggered, isTrue);

      await tester.tap(find.text('نقد و مرور سیاستی'));
      await tester.pump();
      expect(selected, equals(2));
    });

    test('6. SharafAiCubit generates draft and emits SharafAiSuccess', () async {
      final fakeRepo = Section8FakeRepository();
      final cubit = SharafAiCubit(fakeRepo);

      expect(cubit.state, isA<SharafAiInitial>());

      final future = cubit.generateDraft(
        issueId: 'water',
        mode: 0,
        topic: 'هوشمندسازی چاه‌ها',
        text: 'متن یادداشت',
      );

      await future;

      expect(fakeRepo.generateAiDraftCalled, isTrue);
      expect(cubit.state, isA<SharafAiSuccess>());
      final success = cubit.state as SharafAiSuccess;
      expect(success.draftId, equals(88));
      expect(success.result['structured_title'], contains('صورت‌بندی تقنینی'));

      cubit.reset();
      expect(cubit.state, isA<SharafAiInitial>());
    });

    testWidgets('7. SharafPresskitScreen switches issues and submits structured inquiry JSON', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = Section8FakeRepository()
        ..issuesOverride = const [
          SharafIssueModel(
            id: 'water',
            titleFa: 'حکمرانی آب',
            commissionName: 'کمیسیون کشاورزی، آب و منابع طبیعی',
          ),
          SharafIssueModel(
            id: 'access',
            titleFa: 'دسترسی بهتر به فضاهای عمومی',
            commissionName: 'کمیسیون شوراها و امور داخلی کشور',
          ),
        ];

      await tester.pumpWidget(
        MaterialApp(
          home: SharafPresskitScreen(issueId: 'water', repository: fakeRepo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsNothing);
      expect(find.text('دریافت نسخه PDF خلاصه سیاستی'), findsOneWidget);
      expect(find.text('14 مشارکت شبکه'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'دسترسی بهتر به فضاهای عمومی'));
      await tester.pumpAndSettle();

      expect(find.text('۶۴ درصد'), findsOneWidget);

      await tester.tap(find.text('طرح استعلام و پرسش از کمیسیون مجلس'));
      await tester.pumpAndSettle();

      expect(find.text('کمیسیون شوراها و امور داخلی کشور'), findsWidgets);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'گزارش دسترس‌پذیری ایستگاه‌های حمل‌ونقل');
      await tester.enterText(fields.at(2), 'بررسی سهم بودجه مناسب‌سازی شهری');
      await tester.enterText(fields.at(3), 'چرا تنها ۲۸ درصد ناوگان حمل‌ونقل دسترس‌پذیر است؟');

      await tester.tap(find.text('ارسال رسمی پرسش به کمیسیون'));
      await tester.pumpAndSettle();

      expect(fakeRepo.submitMediaInquiryCalled, isTrue);
      expect(fakeRepo.lastMediaInquiryIssueId, 'access');
      expect(fakeRepo.lastMediaInquiryMinistry, 'کمیسیون شوراها و امور داخلی کشور');

      final decoded = jsonDecode(fakeRepo.lastMediaInquiryQuestions!) as Map<String, dynamic>;
      expect(decoded['title'], 'گزارش دسترس‌پذیری ایستگاه‌های حمل‌ونقل');
      expect(decoded['press_angle'], 'بررسی سهم بودجه مناسب‌سازی شهری');
      expect(decoded['target_commission'], 'کمیسیون شوراها و امور داخلی کشور');
      expect(decoded['evidence_summary'], 'چرا تنها ۲۸ درصد ناوگان حمل‌ونقل دسترس‌پذیر است؟');
    });

    testWidgets('8. SharafParliamentBridgeScreen lets MP user submit supervisory inquiry', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = Section8FakeRepository()..currentUserRoleId = 'mp_rep';
      final authCubit = SharafAuthCubit(fakeRepo);
      addTearDown(authCubit.close);
      await authCubit.checkAuth();

      await tester.pumpWidget(
        BlocProvider<SharafAuthCubit>.value(
          value: authCubit,
          child: MaterialApp(
            home: SharafParliamentBridgeScreen(issueId: 'water', repository: fakeRepo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ثبت استعلام نظارتی نماینده'), findsOneWidget);
      await tester.ensureVisible(find.text('ثبت استعلام نظارتی نماینده'));
      await tester.tap(find.text('ثبت استعلام نظارتی نماینده'));
      await tester.pumpAndSettle();

      final field = find.byType(TextFormField);
      await tester.enterText(field, 'جدول دقیق زمان‌بندی تخصیص بودجه فاز اول چیست؟');
      await tester.tap(find.text('ثبت و ارسال استعلام به دبیرخانه'));
      await tester.pumpAndSettle();

      expect(fakeRepo.submitMpInquiryCalled, isTrue);
      expect(fakeRepo.lastMpPacketId, '1');
      expect(fakeRepo.lastMpQuestion, 'جدول دقیق زمان‌بندی تخصیص بودجه فاز اول چیست؟');
    });
  });
}
