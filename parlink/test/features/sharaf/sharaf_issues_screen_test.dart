import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issue_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issues_screen.dart';

class MockSharafRepoForIssues implements SharafRepository {
  final user = const SharafUserModel(
    id: 1,
    phone: '09121111111',
    roleId: 'university_prof',
    fullName: 'آناهیتا مهر',
    title: 'عضو هیئت علمی',
    organization: 'دانشگاه نمونه',
    expertiseArea: 'حکمرانی آب',
    impactScore: 10,
  );

  List<SharafRecordModel> myRecords = const [];
  bool failApply = false;

  @override
  Future<SharafUserModel?> getCachedUser() async => user;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => user;

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => SharafIssueModel.defaultDemoIssues;

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => myRecords;

  @override
  Future<({
    SharafIssueModel issue,
    List<SharafWorkgroupModel> workgroups,
    List<SharafInvitationModel> invitations,
    String? userJoinStatus,
  })> getIssueDetail(String issueId) async {
    final issue = SharafIssueModel.defaultDemoIssues.firstWhere(
      (e) => e.id == issueId,
      orElse: () => const SharafIssueModel(
        id: 'access',
        titleFa: 'دسترسی بهتر به فضاهای عمومی',
        commissionName: 'اجتماعی و شهری',
        summaryFa: 'شناخت تجربه استفاده از فضای عمومی',
        output: 'گزارش کوتاه از مانع‌ها و پیشنهادها',
        owner: 'دبیر گروه اجتماعی و شهری',
        skills: ['شهرسازی', 'حقوق', 'تجربهٔ میدانی'],
        roleReasonFa: 'پژوهش و شواهد لازم برای تصمیم',
        workgroupsCount: 1,
      ),
    );
    return (
      issue: issue,
      workgroups: const [
        SharafWorkgroupModel(
          id: 10,
          issueId: 'access',
          nameFa: 'کارگروه مناسب‌سازی معابر شهری',
          leadName: 'دکتر مریم کریمی',
        ),
      ],
      invitations: const [
        SharafInvitationModel(
          id: 99,
          issueId: 'access',
          targetRoleId: 'academia',
          titleFa: 'فراخوان ارزیابی استانداردهای دسترسی‌پذیری',
          taskDescriptionFa: 'مرور شاخص‌های حقوقی و شهرسازی.',
          requiredSkills: 'شهرسازی، حقوق',
        ),
      ],
      userJoinStatus: 'none',
    );
  }

  @override
  Future<void> applyToIssue(String issueId, {int? invitationId, bool claimedTask = false}) async {
    if (failApply) {
      throw Exception('خطا در اتصال به سرور');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('SharafIssuesScreen renders exact Issues UI matching design and demo', (tester) async {
    final mockRepo = MockSharafRepoForIssues();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafIssuesScreen(
            repository: mockRepo,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // ۱. اپ‌بار شرف در صفحات فرعی نمایش داده نمی‌شود
    expect(find.text('پارلینک'), findsNothing);
    expect(find.text('شرف'), findsNothing);

    // ۲. بررسی خط بازگشت (Backline)
    expect(find.text('مسائل مرتبط'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);

    // ۳. بررسی فیلد جستجو و عدم وجود واترمارک دمو
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('جستجو در موضوع‌ها...'), findsOneWidget);
    expect(find.text('فرصت‌های این فهرست، دادهٔ نمونهٔ دمو هستند.'), findsNothing);

    // ۴. بررسی کارت‌های مسئله
    // کارت ۱: کاهش هدررفت آب در شهرستان نمونه
    expect(find.text('کاهش هدررفت آب در شهرستان نمونه'), findsOneWidget);
    expect(find.text('آب و محیط زیست'), findsOneWidget);
    expect(find.text('مناسب نقش شما: پژوهش و شواهد لازم برای تصمیم'), findsWidgets);
    expect(find.text('برای بررسی موانع اجرایی و ارائهٔ پیشنهادهای قابل‌بررسی، یک گروه چندتخصصی شکل می‌گیرد.'), findsOneWidget);
    expect(find.text('پژوهش'), findsWidgets);
    expect(find.text('تجربهٔ محلی'), findsOneWidget);

    // کارت ۲: دسترسی بهتر به فضاهای عمومی
    expect(find.text('دسترسی بهتر به فضاهای عمومی'), findsOneWidget);
    expect(find.text('اجتماعی و شهری'), findsOneWidget);
    expect(find.text('شهرسازی'), findsOneWidget);

    // دکمه‌های «مشاهدهٔ مسئله» و بخش پیشنهاد مسئله جدید در پایین صفحه
    expect(find.text('مشاهدهٔ مسئله'), findsNWidgets(3));
    expect(find.text('موضوعی برای طرح در شبکه دارید؟'), findsOneWidget);
    expect(find.text('پیشنهاد یک مسئله'), findsOneWidget);

    // ۵. تست فیلتر جستجو
    await tester.enterText(find.byType(TextField), 'هدررفت آب');
    await tester.pumpAndSettle();

    expect(find.text('کاهش هدررفت آب در شهرستان نمونه'), findsOneWidget);
    expect(find.text('دسترسی بهتر به فضاهای عمومی'), findsNothing);
  });

  testWidgets('Sharaf student home uses مسائل مرتبط instead of موضوع‌های من', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final studentUser = const SharafUserModel(
      id: 2,
      phone: '09122222222',
      roleId: 'student',
      fullName: 'دانشجوی نمونه',
    );
    final repo = _StudentMockRepo(studentUser);

    await tester.pumpWidget(
      MaterialApp(
        home: SharafHomeScreen(
          isStandalone: false,
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('موضوع‌های من'), findsNothing);
    expect(find.text('مسائل مرتبط'), findsOneWidget);
  });

  testWidgets('SharafIssuesScreen displays user proposals and navigates to propose issue form', (tester) async {
    final mockRepo = MockSharafRepoForIssues()
      ..myRecords = [
        SharafRecordModel(
          id: 'rec_prop_1',
          userId: 1,
          issueId: 'water',
          kind: 'issue',
          title: 'ساخت سایه‌بان ایمن در ایستگاه‌ها',
          status: 'submitted',
          fieldsData: const {
            'category': 'اجتماعی و شهری',
            'summary': 'بررسی گرمازدگی و دسترسی ایستگاه‌های اتوبوس.',
          },
          createdAt: DateTime(2026, 11, 25),
          updatedAt: DateTime(2026, 11, 25),
        ),
      ];

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafIssuesScreen(repository: mockRepo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('پیشنهادهای مسئلهٔ من'), findsOneWidget);
    expect(find.text('ساخت سایه‌بان ایمن در ایستگاه‌ها'), findsOneWidget);
    expect(find.text('در انتظار بررسی'), findsOneWidget);

    await tester.ensureVisible(find.text('پیشنهاد یک مسئله'));
    await tester.tap(find.text('پیشنهاد یک مسئله'));
    await tester.pumpAndSettle();

    expect(find.text('ارسال مسئله برای بررسی'), findsOneWidget);
    expect(find.text('حوزه یا کمیسیون مرتبط (اختیاری)'), findsOneWidget);
  });

  testWidgets('SharafIssueDetailScreen displays workgroups, invitations and real apply error handling', (tester) async {
    final mockRepo = MockSharafRepoForIssues()..failApply = true;

    await tester.pumpWidget(
      MaterialApp(
        home: SharafIssueDetailScreen(
          issueId: 'access',
          repository: mockRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('دسترسی بهتر به فضاهای عمومی'), findsOneWidget);
    expect(find.text('کارگروه مناسب‌سازی معابر شهری'), findsOneWidget);
    expect(find.text('دبیر کارگروه: دکتر مریم کریمی'), findsOneWidget);
    expect(find.text('فراخوان ارزیابی استانداردهای دسترسی‌پذیری'), findsOneWidget);

    await tester.tap(find.text('اعلام آمادگی برای همکاری'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تأیید و ارسال'));
    await tester.pumpAndSettle();

    expect(find.textContaining('خطا در ثبت درخواست'), findsOneWidget);
    expect(find.text('اعلام آمادگی برای همکاری'), findsOneWidget);
  });
}

class _StudentMockRepo extends MockSharafRepoForIssues {
  final SharafUserModel studentUser;
  _StudentMockRepo(this.studentUser);

  @override
  Future<SharafUserModel?> getCachedUser() async => studentUser;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => studentUser;

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async => const {};

  @override
  Future<List<SharafNoticeModel>> getNotices() async => const [];
}
