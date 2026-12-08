import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_field_board_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issue_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_school_mission_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_student_task_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';

class FakeRemainingRepo implements SharafRepository {
  @override
  Future<SharafUserModel?> getCachedUser() async => null;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    return const SharafUserModel(id: 1, phone: '09120000000', roleId: 'academia', fullName: 'آناهیتا مهر');
  }

  String _issueJoinStatus = 'none';

  @override
  Future<({
    SharafIssueModel issue,
    List<SharafWorkgroupModel> workgroups,
    List<SharafInvitationModel> invitations,
    String? userJoinStatus,
  })> getIssueDetail(String issueId) async {
    return (
      issue: const SharafIssueModel(
        id: 'water',
        titleFa: 'کاهش هدررفت آب در شهرستان نمونه',
        commissionName: 'آب و محیط زیست',
      ),
      workgroups: <SharafWorkgroupModel>[],
      invitations: <SharafInvitationModel>[],
      userJoinStatus: _issueJoinStatus,
    );
  }

  @override
  Future<void> applyToIssue(String issueId, {int? invitationId, bool claimedTask = false}) async {
    _issueJoinStatus = 'pending';
  }

  final List<SharafRecordModel> customRecords = [];
  String? lastFieldBoardProvince;
  final List<Map<String, dynamic>> boardReports = [
    {
      'id': 'rec_f_1',
      'issue_id': 'water',
      'issue_title': 'حکمرانی آب',
      'title': 'نشتی لوله اصلی منطقه ۳',
      'province': 'اصفهان',
      'observations': 'هدررفت آب شرب در تقاطع خیابان اصلی گزارش شده است.',
      'community_impact': 'قطع مکرر فشار آب در بلوک‌های اطراف',
      'reporting_entity': 'انجمن زیست‌یار اصفهان',
      'safe_anon_verified': true,
    },
    {
      'id': 'rec_f_2',
      'issue_id': 'energy',
      'issue_title': 'ناترازی انرژی و سوخت',
      'title': 'اتلاف حرارتی در مرکز آموزشی',
      'province': 'تهران',
      'observations': 'پنجره‌های فرسوده باعث اتلاف انرژی گرمایشی شده است.',
      'community_impact': 'افزایش مصرف گاز در نیمه دوم سال',
      'reporting_entity': 'دیده‌بان شهری تهران',
      'safe_anon_verified': true,
    },
  ];

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => const [
        SharafIssueModel(id: 'water', titleFa: 'کاهش هدررفت آب در شهرستان نمونه', commissionName: 'آب و محیط زیست'),
        SharafIssueModel(id: 'energy', titleFa: 'ناترازی انرژی و سوخت', commissionName: 'انرژی'),
      ];

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => customRecords;

  @override
  Future<List<Map<String, dynamic>>> getFieldBoard({String? province}) async {
    lastFieldBoardProvince = province;
    if (province != null && province.isNotEmpty) {
      return boardReports.where((r) => r['province'] == province).toList();
    }
    return List<Map<String, dynamic>>.from(boardReports);
  }

  bool failStudentTasksLoad = false;
  bool failClaimStudentTask = false;
  final Set<int> _claimedTaskIds = {};
  final Map<int, List<Map<String, dynamic>>> _taskSubmissions = {};
  int _impactScore = 0;

  @override
  Future<SharafRecordModel> createRecord({
    required String issueId,
    required String kind,
    required String title,
    required Map<String, dynamic> fields,
    String visibility = 'group_only',
    String status = 'submitted',
  }) async {
    final taskId = int.tryParse(fields['student_task_id']?.toString() ?? '1') ?? 1;
    final recId = 'rec_student_${DateTime.now().millisecondsSinceEpoch}';
    final nowIso = DateTime.now().toIso8601String();
    final normalizedStatus =
        (status == 'draft' || visibility == 'draft') ? 'draft' : status;
    final subMap = <String, dynamic>{
      'id': recId,
      'user_id': 1,
      'issue_id': issueId,
      'kind': kind,
      'title': title,
      'status': normalizedStatus,
      'visibility': visibility == 'draft' ? 'group_only' : visibility,
      'fields_data': fields,
      'attachment_url': fields['attachment_url'],
      'attachment_name': fields['attachment_name'],
      'attachment_size': fields['attachment_size'],
      'created_at': nowIso,
      'updated_at': nowIso,
      'feedbacks': <Map<String, dynamic>>[],
    };
    _taskSubmissions.putIfAbsent(taskId, () => []).add(subMap);
    return SharafRecordModel.fromJson(subMap);
  }

  @override
  Future<Map<String, dynamic>> getStudentTasks() async {
    if (failStudentTasksLoad) {
      throw Exception('خطای اتصال به سرور');
    }
    return {
      'impact_score': _impactScore,
      'tasks': [
        {
          'id': 1,
          'issue_id': 'water',
          'issue_title': 'کاهش هدررفت آب در شهرستان نمونه',
          'commission_name': 'کمیسیون کشاورزی و آب',
          'badge_label_fa': 'فعالیت مقدماتی · با بازخورد راهنما',
          'title_fa': 'دو رویکرد، یک مسئله',
          'summary_fa':
              'چطور می‌شود هدررفت آب در مدرسه یا محله را کمتر کرد؟ در این فعالیت، دو راهکار اصلی مقایسه می‌شود.',
          'approaches': [
            {
              'title': 'رویکرد اول: اطلاع‌رسانی',
              'body': 'آگاه‌سازی دانش‌آموزان و خانواده‌ها درباره روش‌های ساده صرفه‌جویی.',
            },
            {
              'title': 'رویکرد دوم: رفع نشتی',
              'body': 'گزارش شیرهای خراب و نشتی لوله‌ها با مستندسازی عکس.',
            },
          ],
          'expected_output_fa': 'یک گزارش کوتاه مقایسه‌ای + طرح یک پرسش از کارشناسان.',
          'mentor_name_fa': 'دبیر علمی کارگروه',
          'form_kind': 'assignment',
          'points_reward': 20,
          'is_claimed': _claimedTaskIds.contains(1) || (_taskSubmissions[1]?.isNotEmpty ?? false),
          'claim_status': (_taskSubmissions[1]?.isNotEmpty ?? false)
              ? 'submitted'
              : (_claimedTaskIds.contains(1) ? 'claimed' : 'none'),
          'submissions': _taskSubmissions[1] ?? <Map<String, dynamic>>[],
        },
        {
          'id': 2,
          'issue_id': 'energy',
          'issue_title': 'ناترازی انرژی و سوخت',
          'commission_name': 'کمیسیون انرژی',
          'badge_label_fa': 'پژوهش داده‌محور · کمیسیون انرژی',
          'title_fa': 'مقایسه سازوکار تخصیص یارانه انرژی',
          'summary_fa': 'تجربه سیاست‌های جبرانی انرژی را با هدف کاهش تلفات شبکه بررسی کنید.',
          'approaches': [
            {
              'title': 'گزینه اول: سهمیه‌بندی مبتنی بر کد ملی',
              'body': 'تخصیص مستقیم سهمیه به اشخاص با امکان تبادل شفاف مازاد سهمیه.',
            },
          ],
          'expected_output_fa': 'تحلیل تطبیقی موانع اجرایی و یک شاخص ارزیابی.',
          'mentor_name_fa': 'مهندس حمید فرهمند',
          'form_kind': 'assignment',
          'points_reward': 15,
          'is_claimed': _claimedTaskIds.contains(2),
          'claim_status': _claimedTaskIds.contains(2) ? 'claimed' : 'none',
          'submissions': <Map<String, dynamic>>[],
        },
        {
          'id': 3,
          'issue_id': 'water',
          'issue_title': 'کاهش هدررفت آب در شهرستان نمونه',
          'commission_name': 'کمیسیون کشاورزی و آب',
          'badge_label_fa': 'پژوهش میدانی · کمیسیون کشاورزی و آب',
          'title_fa': 'ارزیابی الگوی مصرف آب در مدارس',
          'summary_fa': 'داده‌های مصرف و وضعیت شیرآلات مدارس را بررسی کنید.',
          'approaches': [
            {
              'title': 'محور اول: پایش تجهیزات کاهنده',
              'body': 'اندازه‌گیری میزان اتلاف شیرآلات و نصب پرلاتور کاهنده.',
            },
          ],
          'expected_output_fa': 'جمع‌بندی یافته‌ها و طرح یک پرسش کارشناسی.',
          'mentor_name_fa': 'دکتر علیرضا میرزایی',
          'form_kind': 'assignment',
          'points_reward': 15,
          'is_claimed': _claimedTaskIds.contains(3),
          'claim_status': _claimedTaskIds.contains(3) ? 'claimed' : 'none',
          'submissions': <Map<String, dynamic>>[],
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> claimStudentTask(int taskId) async {
    if (failClaimStudentTask) {
      throw Exception('خطا در سرور هنگام شروع فعالیت');
    }
    _claimedTaskIds.add(taskId);
    final pts = taskId == 1 ? 20 : 15;
    _impactScore += pts;
    return {
      'claimed': true,
      'task_id': taskId,
      'claim_status': 'claimed',
      'points_awarded': pts,
      'new_impact_score': _impactScore,
      'message': 'فعالیت با موفقیت به فهرست کارهای شما اضافه شد.',
    };
  }

  bool failMissionLoad = false;

  @override
  Future<Map<String, dynamic>> getCurrentMission() async {
    if (failMissionLoad) {
      throw Exception('خطای بارگذاری مأموریت');
    }
    return {
      'issue_id': 'water',
      'stage': 1,
      'points_reward': 10,
      'available_observations': [
        {
          'id': 1,
          'issue_id': 'water',
          'title': 'هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها',
          'description': 'بازبودن شیرهای آبیاری در ساعات گرمای روز.',
        },
      ],
      'feedbacks': <Map<String, dynamic>>[],
    };
  }

  @override
  Future<Map<String, dynamic>> progressMission(int stage, {Map<String, dynamic>? data}) async {
    return {'stage': stage + 1, 'status': stage == 2 ? 'submitted' : 'in_progress'};
  }

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async {
    return {
      'issue_id': 'water',
      'issue_title': 'کاهش هدررفت آب در شهرستان نمونه',
      'steps': [],
      'packet': null,
      'records_summary': {'total_submitted': 14, 'total_approved': 6},
    };
  }

  final List<Map<String, dynamic>> _fakeMessages = [];

  @override
  Future<Map<String, dynamic>> getWorkspaceOverview(String issueId) async {
    return {
      'issue': {
        'id': issueId,
        'title_fa': 'کاهش هدررفت آب در شهرستان نمونه',
        'commission_name': 'آب و محیط زیست',
      },
      'workgroups': [
        {
          'id': 1,
          'issue_id': issueId,
          'name_fa': 'کارگروه حکمرانی آب',
          'lead_name': 'دکتر علیرضا کریمی',
          'status': 'active',
        },
      ],
      'members': [
        {
          'user_id': 10,
          'full_name': 'دکتر مریم کریمی',
          'role_id': 'academia',
          'role_title': 'اندیشه‌ورزان و دانشگاهیان',
          'organization': 'دانشگاه تهران',
          'join_status': 'accepted',
          'is_me': false,
        },
      ],
      'recent_outputs': [
        {
          'id': 'rec_wg_1',
          'title': 'تحلیل سیاستی بازچرخانی آب صنعتی',
          'kind': 'output',
          'status': 'approved',
          'version': 2,
          'author_label': 'دانشگاه تهران',
        },
      ],
      'stats': {
        'accepted_members_count': 1,
        'pending_members_count': 0,
        'total_outputs_count': 1,
        'approved_outputs_count': 1,
      },
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getWorkspaceMessages(String issueId) async => _fakeMessages;

  @override
  Future<Map<String, dynamic>> sendWorkspaceMessage(String issueId, String message) async {
    final msg = {
      'id': _fakeMessages.length + 1,
      'issue_id': issueId,
      'author_name': 'من',
      'author_role': 'عضو کارگروه',
      'message_text': message,
      'time': '12:00',
    };
    _fakeMessages.add(msg);
    return msg;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Parlink Sharaf Remaining Screens UI Alignment Tests', () {
    testWidgets('1. SharafIssueDetailScreen renders exact issue UI matching demo', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafIssueDetailScreen(
            issueId: 'water',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('جزئیات مسئله'), findsOneWidget);
      expect(find.text('آب و محیط زیست'), findsOneWidget);
      expect(find.text('کاهش هدررفت آب در شهرستان نمونه'), findsOneWidget);
      expect(find.text('خروجی موردانتظار'), findsOneWidget);
      expect(find.text('مسئول پیگیری'), findsOneWidget);
      expect(find.text('اعلام آمادگی برای همکاری'), findsOneWidget);

      // Tap apply button
      await tester.tap(find.text('اعلام آمادگی برای همکاری'));
      await tester.pumpAndSettle();

      expect(find.text('تأیید و ارسال'), findsOneWidget);
      await tester.tap(find.text('تأیید و ارسال'));
      await tester.pumpAndSettle();

      expect(find.text('اعلام آمادگی شما با موفقیت ثبت شده و در انتظار بررسی مسئول کارگروه است.'), findsOneWidget);
    });

    testWidgets('2. SharafWorkspaceScreen loads real members, outputs, and live workspace chat', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafWorkspaceScreen(
            issueId: 'water',
            isJoined: true,
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('فضای همکاری'), findsOneWidget);
      expect(find.text('گروه محدود به اعضای پذیرفته‌شده'), findsOneWidget);
      expect(find.text('فعالیت شما'), findsOneWidget);
      expect(find.text('آماده‌کردن و ارسال نتیجه'), findsOneWidget);
      expect(find.text('اعضای کارگروه'), findsOneWidget);
      expect(find.text('دکتر مریم کریمی'), findsOneWidget);
      expect(find.text('عضو فعال'), findsOneWidget);
      expect(find.textContaining('پژوهشگر و متخصص همکار'), findsNothing);
      expect(find.text('گفتگوی این همکاری'), findsOneWidget);
      expect(find.text('زنده • همگام‌سازی لحظه‌ای'), findsOneWidget);
      expect(find.text('ارسال پیام به کارگروه'), findsOneWidget);
      expect(find.text('برون‌دادهای ثبت‌شده کارگروه'), findsOneWidget);
      expect(find.text('تحلیل سیاستی بازچرخانی آب صنعتی'), findsOneWidget);
      expect(find.text('تأیید کارگروه'), findsOneWidget);

      // Enter a message and submit
      await tester.enterText(find.byType(TextField), 'سلام، یادداشت تحلیلی آماده شد.');
      await tester.tap(find.text('ارسال پیام به کارگروه'));
      await tester.pumpAndSettle();

      expect(find.text('سلام، یادداشت تحلیلی آماده شد.'), findsOneWidget);
      expect(find.byIcon(Icons.done_all_rounded), findsWidgets);
    });

    testWidgets('3. SharafParliamentBridgeScreen renders exact parliament path matching demo', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafParliamentBridgeScreen(
            issueId: 'water',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('مسیر تا مجلس'), findsOneWidget);
      expect(find.text('پل دانش و تجربه با مجلس'), findsOneWidget);
      expect(find.text('مسیر پیشنهادی شرف در دل پارلینک'), findsOneWidget);
      expect(find.text('مشارکت تخصصی شما'), findsOneWidget);
      expect(find.text('مسائل مرتبط'), findsOneWidget);
      expect(find.text('کاهش هدررفت آب در شهرستان نمونه'), findsOneWidget);
      expect(find.text('دریافت نسخه PDF خلاصه سیاستی'), findsOneWidget);
      expect(find.textContaining('برای نمایش محصول پیشنهاد شده'), findsNothing);
    });

    testWidgets('4. SharafStudentTaskScreen renders swipeable peek carousel without chips and claims tasks', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafStudentTaskScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('فعالیت‌های دانشجویی'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('فعالیت مقدماتی · با بازخورد راهنما'), findsOneWidget);
      expect(find.text('دو رویکرد، یک مسئله'), findsOneWidget);
      expect(find.text('رویکرد اول: اطلاع‌رسانی'), findsOneWidget);
      expect(find.text('رویکرد دوم: رفع نشتی'), findsOneWidget);
      expect(find.text('سوابق ارسال و بازخورد راهنما'), findsOneWidget);

      final activeActionBtn = find.byWidgetPredicate(
        (w) => w is AppSemantics && w.identifier == SemanticsIds.sharafStudentTaskAction,
      );
      expect(activeActionBtn, findsOneWidget);
      expect(
        find.descendant(of: activeActionBtn, matching: find.text('این فعالیت را شروع می‌کنم')),
        findsOneWidget,
      );

      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: activeActionBtn, matching: find.text('ادامه و ارسال فعالیت')),
        findsOneWidget,
      );
      expect(find.text('20 امتیاز اثرگذاری · 1 از 3 فعالیت آغاز شده'), findsOneWidget);

      // Swipe horizontally in RTL to switch to the next task card
      await tester.drag(find.byType(PageView), const Offset(500, 0));
      await tester.pumpAndSettle();

      expect(find.text('مقایسه سازوکار تخصیص یارانه انرژی'), findsOneWidget);
      expect(
        find.descendant(of: activeActionBtn, matching: find.text('این فعالیت را شروع می‌کنم')),
        findsOneWidget,
      );
      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      expect(find.text('35 امتیاز اثرگذاری · 2 از 3 فعالیت آغاز شده'), findsOneWidget);
    });

    testWidgets('5. SharafStudentTaskScreen surfaces real API errors without fake claim state and recovers on retry', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo()..failStudentTasksLoad = true;

      await tester.pumpWidget(
        MaterialApp(
          home: SharafStudentTaskScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تلاش مجدد'), findsOneWidget);
      expect(find.text('دو رویکرد، یک مسئله'), findsNothing);

      // Recovery on retry, then fail claim request -> button must stay unclaimed
      repo.failStudentTasksLoad = false;
      repo.failClaimStudentTask = true;
      await tester.tap(find.text('تلاش مجدد'));
      await tester.pumpAndSettle();

      final activeActionBtn = find.byWidgetPredicate(
        (w) => w is AppSemantics && w.identifier == SemanticsIds.sharafStudentTaskAction,
      );
      expect(find.text('دو رویکرد، یک مسئله'), findsOneWidget);
      expect(
        find.descendant(of: activeActionBtn, matching: find.text('این فعالیت را شروع می‌کنم')),
        findsOneWidget,
      );

      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: activeActionBtn, matching: find.text('این فعالیت را شروع می‌کنم')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: activeActionBtn, matching: find.text('ادامه و ارسال فعالیت')),
        findsNothing,
      );
    });

    testWidgets('6. SharafSchoolMissionScreen loads observations from server and surfaces API errors', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo()..failMissionLoad = true;
      await tester.pumpWidget(
        MaterialApp(
          home: SharafSchoolMissionScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تلاش مجدد'), findsOneWidget);
      expect(find.text('هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها'), findsNothing);

      repo.failMissionLoad = false;
      await tester.tap(find.text('تلاش مجدد'));
      await tester.pumpAndSettle();

      expect(find.text('هدررفت آب در آبیاری فضای سبز شهری و پارک‌ها'), findsOneWidget);
    });

    testWidgets('7. SharafFieldBoardScreen connects to real collective field board and filters', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();
      repo.customRecords.add(
        SharafRecordModel(
          id: 'my_field_1',
          userId: 1,
          issueId: 'water',
          issueTitle: 'حکمرانی آب',
          kind: 'field',
          title: 'مشاهده شبکه فرسوده محله',
          status: 'submitted',
          createdAt: DateTime(2026, 11, 20),
          updatedAt: DateTime(2026, 11, 20),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SharafFieldBoardScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('گزارش مشترک'), findsOneWidget);
      expect(find.text('مشاهده‌های کنار هم'), findsOneWidget);
      expect(find.text('2 گزارش'), findsOneWidget);
      expect(find.text('2 استان / محدوده'), findsOneWidget);
      expect(find.text('انجمن زیست‌یار اصفهان'), findsOneWidget);
      expect(find.text('دیده‌بان شهری تهران'), findsOneWidget);
      expect(find.text('تشکل مردمی محلی'), findsNothing);
      expect(find.text('موضوع: هدررفت آب'), findsNothing);
      expect(find.text('افزودن مشاهدهٔ مجموعهٔ من'), findsOneWidget);
      expect(find.text('مشارکت‌های مجموعهٔ من'), findsOneWidget);
      expect(find.text('مشاهده شبکه فرسوده محله'), findsOneWidget);

      // تست فیلتر استانی واقعی از سمت متد getFieldBoard
      await tester.tap(find.text('اصفهان').first);
      await tester.pumpAndSettle();

      expect(repo.lastFieldBoardProvince, equals('اصفهان'));
      expect(find.text('نشتی لوله اصلی منطقه ۳'), findsOneWidget);
      expect(find.text('اتلاف حرارتی در مرکز آموزشی'), findsNothing);
    });

    test('8. SharafApiClient & SharafRepositoryImpl parse both nested data and flat PHP Response::success payloads', () async {
      SharedPreferences.setMockInitialValues({'sharaf_auth_token': 'test-jwt'});

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/api/sharaf/education/tasks')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'impact_score': 10,
                'tasks': [
                  {'id': 1, 'title_fa': 'دو رویکرد، یک مسئله', 'is_claimed': false},
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/education/tasks/claim')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'claimed_task': true,
              'points_awarded': 10,
              'new_impact_score': 10,
              'claim_status': 'claimed',
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/education/missions/progress')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'stage': 3,
              'status': 'submitted',
              'points_awarded': 10,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/records') && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'record_id': 'rec_water_abc123',
              'status': 'submitted',
              'version': 1,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/civic/field-board') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'total_reports': 1,
                'provinces_represented': 1,
                'reports': [
                  {
                    'id': 'rec_field_1',
                    'issue_id': 'water',
                    'issue_title': 'حکمرانی آب',
                    'title': 'گزارش اصفهان',
                    'province': 'اصفهان',
                    'observations': 'افت آبخوان دشت شمالی',
                    'reporting_entity': 'انجمن زیست',
                    'safe_anon_verified': true,
                  }
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/civic/field-report') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['location_province'], 'فارس');
          expect(body['observations'], 'خشک‌شدن قنات تاریخی');
          expect(body['safe'], isTrue);
          return http.Response(
            jsonEncode({'success': true, 'record_id': 'rec_field_2', 'status': 'submitted'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/workspace/water/overview') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'issue': {'id': 'water', 'title_fa': 'حکمرانی آب'},
                'members': [
                  {'user_id': 9, 'full_name': 'دکتر سهرابی', 'join_status': 'accepted'},
                ],
                'stats': {'accepted_members_count': 1, 'total_outputs_count': 2},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/media/presskit/access') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'issue': {'id': 'access', 'title': 'دسترسی عمومی', 'title_fa': 'دسترسی عمومی'},
                'background_summary': 'خلاصه دسترسی',
                'verified_statistics': [],
                'downloadable_digest_url': '/api/sharaf/parliament/digest/access.pdf',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/media/inquiry') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['issue_id'], 'access');
          expect(body['title'], 'گزارش شهری');
          expect(body['press_angle'], 'بودجه معابر');
          expect(body['target_commission'], 'کمیسیون شوراها');
          expect(body['evidence_summary'], 'چرا معابر مناسب‌سازی نشده‌اند؟');
          expect(body['questions'], 'چرا معابر مناسب‌سازی نشده‌اند؟');
          return http.Response(
            jsonEncode({'success': true, 'record_id': 'rec_q_1', 'status': 'submitted'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/parliament/pipeline/water') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'issue_id': 'water',
                'issue_title': 'حکمرانی آب',
                'pipeline_steps': [
                  {'step': 1, 'title': 'مرحله اول', 'status': 'completed'},
                ],
                'approved_records': [
                  {'id': 'rec_1', 'title': 'طرح اصلاح آبیاری', 'status': 'approved'},
                ],
                'packet': {'id': 'pkt_1', 'packet_ref': 'p-1403', 'title_fa': 'بسته آب', 'summary_fa': 'خلاصه'},
                'records_summary': {'total_submitted': 5, 'total_approved': 1},
                'digest_pdf_url': '/api/sharaf/parliament/digest/water.pdf',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/parliament/packet/pkt_1/mp-inquiry') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['question_text'], 'برنامه زمان‌بندی فاز اول چیست؟');
          return http.Response(
            jsonEncode({'success': true, 'status': 'question_received', 'packet_id': 'pkt_1'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/home/overview') && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user': {'id': 1, 'impact_score': 45, 'profile_completion': 0.84},
                'continue_work': {
                  'primary_item': {'item_type': 'draft', 'title': 'پیش‌نویس گزارش آب'},
                  'counts': {'drafts': 1, 'pending_invitations': 2},
                },
                'unread_invitations_count': 2,
                'events': [
                  {'id': 1, 'title_fa': 'نشست کمیسیون آب'},
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/sharaf/events') && request.method == 'GET') {
          expect(request.url.queryParameters['issue_id'], 'water');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 1, 'issue_id': 'water', 'title_fa': 'نشست کمیسیون آب'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{"success":false,"message":"Not found"}', 404);
      });

      final client = SharafApiClient(client: mockHttp);
      final repo = SharafRepositoryImpl(apiClient: client);

      final tasks = await repo.getStudentTasks();
      expect((tasks['tasks'] as List).length, 1);

      final claimRes = await repo.claimStudentTask(1);
      expect(claimRes['claimed_task'], isTrue);
      expect(claimRes['points_awarded'], 10);

      final progRes = await repo.progressMission(2, data: {'issue_id': 'water', 'idea_text': 'تست'});
      expect(progRes['stage'], 3);
      expect(progRes['status'], 'submitted');

      final rec = await repo.createRecord(
        issueId: 'water',
        kind: 'assignment',
        title: 'گزارش تستی',
        fields: {'student_task_id': '1', 'summary': 'خلاصه تستی کافی است'},
      );
      expect(rec.id, 'rec_water_abc123');
      expect(rec.status, 'submitted');

      final board = await repo.getFieldBoard(province: 'اصفهان');
      expect(board.length, 1);
      expect(board.first['reporting_entity'], 'انجمن زیست');

      await repo.submitFieldReport(
        province: 'فارس',
        location: 'شیراز',
        description: 'خشک‌شدن قنات تاریخی',
        isAnonymous: true,
      );

      final wsOverview = await repo.getWorkspaceOverview('water');
      expect((wsOverview['members'] as List).length, 1);
      expect((wsOverview['stats'] as Map)['accepted_members_count'], 1);

      final presskit = await repo.getPresskit('access');
      expect((presskit['issue'] as Map)['title_fa'], 'دسترسی عمومی');

      await repo.submitMediaInquiry(
        'access',
        jsonEncode({
          'title': 'گزارش شهری',
          'press_angle': 'بودجه معابر',
          'target_commission': 'کمیسیون شوراها',
          'evidence_summary': 'چرا معابر مناسب‌سازی نشده‌اند؟',
        }),
        targetMinistry: 'کمیسیون شوراها',
      );

      final pipeline = await repo.getParliamentPipeline('water');
      expect((pipeline['pipeline_steps'] as List).length, 1);
      expect((pipeline['approved_records'] as List).length, 1);

      final mpRes = await repo.submitMpInquiry('pkt_1', 'برنامه زمان‌بندی فاز اول چیست؟');
      expect(mpRes['status'], 'question_received');

      final homeOv = await repo.getHomeOverview();
      expect((homeOv['user'] as Map)['impact_score'], 45);
      expect(homeOv['unread_invitations_count'], 2);

      final evs = await repo.getEvents(issueId: 'water');
      expect(evs.length, 1);
      expect(evs.first['title_fa'], 'نشست کمیسیون آب');
    });

    testWidgets('9. SharafStudentTaskScreen preserves carousel height and never overlaps submissions on mobile after returning from form', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = FakeRemainingRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SharafStudentTaskScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      final activeActionBtn = find.byWidgetPredicate(
        (w) => w is AppSemantics && w.identifier == SemanticsIds.sharafStudentTaskAction,
      );
      final activeCardFinder = find.byWidgetPredicate(
        (w) => w is AppSemantics && w.identifier == SemanticsIds.sharafStudentTaskCard(1),
      );

      await tester.ensureVisible(activeActionBtn);
      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      // Now open form and come back without submitting -> triggers _loadTasks(silent: true)
      await tester.ensureVisible(activeActionBtn);
      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      expect(find.text('یافته و تحقیق شما'), findsOneWidget);
      Navigator.of(tester.element(find.text('یافته و تحقیق شما'))).pop();
      await tester.pumpAndSettle();

      var cardRect = tester.getRect(activeCardFinder);
      var subsTitleRect = tester.getRect(find.text('سوابق ارسال و بازخورد راهنما'));
      expect(cardRect.height, greaterThan(480));
      expect(cardRect.bottom, lessThanOrEqualTo(subsTitleRect.top));

      // Open form again, submit response, return and verify geometry + submitted record
      await tester.ensureVisible(activeActionBtn);
      await tester.tap(activeActionBtn);
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), 'یافته پژوهشی کامل درباره کاهش مصرف آب در مدارس.');
      await tester.enterText(fields.at(2), 'هزینه تجهیز شیرآلات کاهنده چقدر است؟');
      await tester.ensureVisible(find.text('ارسال برای راهنما'));
      await tester.tap(find.text('ارسال برای راهنما'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: activeActionBtn, matching: find.text('ارسال گزارش جدید برای این فعالیت')),
        findsOneWidget,
      );
      cardRect = tester.getRect(activeCardFinder);
      subsTitleRect = tester.getRect(find.text('سوابق ارسال و بازخورد راهنما'));
      expect(cardRect.bottom, lessThanOrEqualTo(subsTitleRect.top));
      expect(find.text('گزارش: دو رویکرد، یک مسئله'), findsOneWidget);
    });
  });
}
