import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';

class MockSharafRepoForAi implements SharafRepository {
  MockSharafRepoForAi({String roleId = 'university_prof'})
      : user = SharafUserModel(
          id: 1,
          phone: '09121111111',
          roleId: roleId,
          fullName: 'آناهیتا مهر',
          title: 'عضو هیئت علمی',
          organization: 'دانشگاه صنعتی شریف',
          expertiseArea: 'حکمرانی آب',
          impactScore: 25,
        );

  final SharafUserModel user;

  String? lastIssueId;
  int? lastMode;
  String? lastTopic;
  String? lastText;
  int generateCalls = 0;
  final List<int> deletedDraftIds = [];

  final List<Map<String, dynamic>> savedDrafts = [
    {
      'id': 11,
      'issue_id': 'water',
      'issue_title': 'حکمرانی آب',
      'mode': 0,
      'topic': 'بازچرخانی پساب صنعتی',
      'prompt_text': 'صنایع فولادی پساب تصفیه‌نشده مصرف می‌کنند.',
      'generated_result': {
        'structured_title': 'الزام بازچرخانی پساب در صنایع آب‌بر',
        'summary': 'تحلیل سیاستی درباره جایگزینی پساب تصفیه‌شده با آب شرب و زیرزمینی.',
        'key_points': ['تعیین تکلیف صنایع بالای ۱۰۰ هزار مترمکعب'],
        'evidence_gap': 'آمار دقیق هزینه تصفیه تکمیلی مشخص نیست.',
        'policy_implications': 'اصلاح آیین‌نامه تخصیص آب صنعتی',
        'recommended_kind': 'research',
        'engine': 'parlink_ai_nemotron',
      },
      'created_at': '2026-11-25 12:00:00',
    },
  ];

  @override
  Future<SharafUserModel?> getCachedUser() async => user;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => user;

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => const [
        SharafIssueModel(
          id: 'water',
          titleFa: 'حکمرانی آب',
          commissionName: 'کمیسیون کشاورزی، آب و منابع طبیعی',
        ),
        SharafIssueModel(
          id: 'energy',
          titleFa: 'ناترازی انرژی و سوخت',
          commissionName: 'کمیسیون انرژی',
        ),
      ];

  @override
  Future<List<Map<String, dynamic>>> getSavedAiDrafts() async =>
      List<Map<String, dynamic>>.from(savedDrafts);

  @override
  Future<Map<String, dynamic>> generateAiPolicyDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async {
    generateCalls++;
    lastIssueId = issueId;
    lastMode = mode;
    lastTopic = topic;
    lastText = text;
    final generated = {
      'id': 25,
      'issue_id': issueId,
      'issue_title': 'حکمرانی آب',
      'mode': mode,
      'topic': topic,
      'prompt_text': text,
      'generated_result': {
        'structured_title': 'صورت‌بندی سیاستی: $topic',
        'summary': 'یافته‌های میدانی نشان می‌دهد ۳۰ درصد هدررفت به دلیل فرسودگی شبکه است.',
        'key_points': [
          'اولویت نوسازی شبکه‌های فرسوده توزیع',
          'الزام نصب کنتورهای هوشمند حجمی',
        ],
        'evidence_gap': 'گزارش هزینه-فایده تفکیکی استان‌ها هنوز کامل نیست.',
        'policy_implications': 'تدوین ردیف اعتباری نوسازی در لایحه بودجه',
        'recommended_kind': 'research',
        'engine': 'parlink_ai_nemotron',
      },
      'created_at': '2026-11-25 17:30:00',
    };
    savedDrafts.insert(0, generated);
    return {
      'success': true,
      'draft_id': 25,
      'issue_id': issueId,
      'issue_title': 'حکمرانی آب',
      'mode': mode,
      'mode_name': 'شکاف شواهد',
      'result': generated['generated_result'],
    };
  }

  @override
  Future<void> deleteSavedAiDraft(int draftId) async {
    deletedDraftIds.add(draftId);
    savedDrafts.removeWhere((d) => d['id'] == draftId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SharafAiStudioScreen connects to real AI draft generation, history, and SharafFormScreen', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockRepo = MockSharafRepoForAi(roleId: 'university_prof');

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafAiStudioScreen(repository: mockRepo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // هدر داخلی شرف نمایش داده می‌شود (بدون AppBar سراسری)
    expect(find.text('پارلینک'), findsNothing);
    expect(find.text('دستیار من'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.text('همراه پژوهش و تصمیم'), findsOneWidget);

    // مسائل واقعی بارگذاری شده و هیچ متن دمو/نمونه وجود ندارد
    expect(find.text('حکمرانی آب'), findsWidgets);
    expect(find.textContaining('شهرستان نمونه'), findsNothing);
    expect(find.textContaining('دیدن پیشنهاد نمونه'), findsNothing);

    // نوار پیش‌نویس ابری
    expect(find.text('تاریخچه (1)'), findsOneWidget);

    // تغییر حالت به «شکاف شواهد» و ارسال متن واقعی به بک‌اند
    await tester.tap(find.text('شکاف شواهد'));
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(1), '۳۰ درصد هدررفت آب به علت فرسودگی شبکه است.');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('دریافت تحلیل و صورت‌بندی هوشمند'));
    await tester.tap(find.text('دریافت تحلیل و صورت‌بندی هوشمند'));
    await tester.pumpAndSettle();

    expect(mockRepo.generateCalls, equals(1));
    expect(mockRepo.lastIssueId, equals('water'));
    expect(mockRepo.lastMode, equals(1));
    expect(mockRepo.lastText, equals('۳۰ درصد هدررفت آب به علت فرسودگی شبکه است.'));

    // بررسی کارت نتیجه ساختاریافته
    expect(find.text('تحلیل ساختاریافته · مدل هوشمند پارلینک'), findsOneWidget);
    expect(find.text('ذخیره‌شده در حساب'), findsOneWidget);
    expect(find.text('صورت‌بندی سیاستی: حکمرانی آب'), findsOneWidget);
    expect(find.text('گزارش هزینه-فایده تفکیکی استان‌ها هنوز کامل نیست.'), findsOneWidget);
    expect(find.text('تدوین ردیف اعتباری نوسازی در لایحه بودجه'), findsOneWidget);
    expect(find.text('تاریخچه (2)'), findsOneWidget);

    // ذخیره برای بعد و بررسی پیام تایید
    await tester.ensureVisible(find.text('ذخیرهٔ پیشنهاد برای بعد'));
    await tester.tap(find.text('ذخیرهٔ پیشنهاد برای بعد'));
    await tester.pumpAndSettle();
    expect(find.text('تحلیل در فهرست پیش‌نویس‌های ابری حساب شما ذخیره شد.'), findsOneWidget);

    // بازکردن تاریخچه و حذف یک پیش‌نویس از سرور
    await tester.ensureVisible(find.text('تاریخچه (2)'));
    await tester.tap(find.text('تاریخچه (2)'));
    await tester.pumpAndSettle();
    expect(find.text('الزام بازچرخانی پساب در صنایع آب‌بر'), findsOneWidget);
    await tester.tap(find.byTooltip('حذف پیش‌نویس').last);
    await tester.pumpAndSettle();
    expect(mockRepo.deletedDraftIds, contains(11));

    // بستن باتم‌شیت تاریخچه و استفاده در پیش‌نویس فرم
    Navigator.of(tester.element(find.textContaining('پیش‌نویس‌های هوشمند ذخیره‌شده'))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('استفاده در پیش‌نویس من'));
    await tester.tap(find.text('استفاده در پیش‌نویس من'));
    await tester.pumpAndSettle();

    expect(find.byType(SharafFormScreen), findsOneWidget);
    expect(find.text('صورت‌بندی سیاستی: حکمرانی آب'), findsOneWidget);
    expect(find.textContaining('ردیف اعتباری نوسازی'), findsOneWidget);
  });

  testWidgets('SharafAiStudioScreen resolves canonical role specialist accurately', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockRepo = MockSharafRepoForAi(roleId: 'specialist');

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafAiStudioScreen(repository: mockRepo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('همراه تجربه و اجرا'), findsOneWidget);
    expect(find.text('درس تجربه'), findsOneWidget);
    expect(find.text('مدیریت اجرایی'), findsOneWidget);
  });
}
