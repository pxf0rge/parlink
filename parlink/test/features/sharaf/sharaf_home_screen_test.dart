import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';

class _FakeHomeStep5Repo extends Fake implements SharafRepository {
  SharafUserModel user = const SharafUserModel(
    id: 42,
    phone: '09123334455',
    roleId: 'university_prof',
    fullName: 'دکتر مریم رضایی',
    organization: 'دانشگاه تربیت مدرس',
    title: 'دانشیار سیاست‌گذاری',
    expertiseArea: 'حکمرانی آب',
    impactScore: 35,
  );

  Map<String, dynamic> overviewPayload = {
    'user': {
      'id': 42,
      'impact_score': 35,
      'profile_completion': 0.84,
    },
    'gamification': {
      'impact_score': 35,
      'quests': [
        {'id': 'quest_profile', 'title': 'تکمیل پروفایل تخصصی', 'completed': true},
        {'id': 'quest_collaboration', 'title': 'پذیرش همراهی در کارگروه', 'completed': true},
        {'id': 'quest_first_record', 'title': 'ثبت اولین پیشنهاد یا گزارش تخصصی', 'completed': false},
        {'id': 'quest_revision', 'title': 'بازنگری و ارتقای نگارش پیشنهاد', 'completed': false},
        {'id': 'quest_packet', 'title': 'تلفیق در بسته رسمی مجلس شورای اسلامی', 'completed': false},
      ],
    },
    'continue_work': {
      'primary_item': {
        'item_type': 'draft',
        'badge_label': 'پیش‌نویس ذخیره شده',
        'title': 'گزارش ناتمام بازچرخانی پساب شهری',
        'subtitle': 'حکمرانی آب · تکمیل و ارسال نهایی',
        'issue_id': 'water',
        'issue_title': 'حکمرانی آب',
        'record': {
          'id': 'rec_draft_42',
          'user_id': 42,
          'issue_id': 'water',
          'issue_title': 'حکمرانی آب',
          'kind': 'research',
          'title': 'گزارش ناتمام بازچرخانی پساب شهری',
          'version': 1,
          'status': 'draft',
          'visibility': 'group_only',
          'fields_data': {'abstract': 'متن پیش‌نویس آماده تکمیل'},
        },
      },
      'counts': {
        'revisions': 0,
        'drafts': 1,
        'pending_invitations': 2,
        'active_collaborations': 1,
      },
    },
    'unread_invitations_count': 2,
    'events': [
      {
        'id': 2,
        'issue_id': 'water',
        'issue_title': 'حکمرانی آب',
        'target_role_id': 'academia',
        'badge_label_fa': 'نشست تخصصی دانشگاهیان',
        'title_fa': 'از شواهد علمی تا طرح جامع آب',
        'summary_fa': 'بررسی یافته‌های پژوهشی برای کمیسیون کشاورزی',
        'schedule_label_fa': 'سه‌شنبه‌ها · ساعت ۱۸:۳۰',
        'location_fa': 'میز شرف',
      },
    ],
  };

  List<SharafIssueModel> issuesPayload = const [
    SharafIssueModel(
      id: 'water',
      titleFa: 'حکمرانی آب',
      commissionName: 'کمیسیون کشاورزی و آب',
    ),
  ];

  List<SharafRecordModel> myRecordsPayload = const [];
  Map<String, dynamic> gamificationPayload = const {};

  @override
  Future<SharafUserModel?> getCachedUser() async => user;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => user;

  @override
  Future<List<SharafNoticeModel>> getNotices() async => const [];

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => issuesPayload;

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async => gamificationPayload;

  @override
  Future<Map<String, dynamic>> getHomeOverview() async => overviewPayload;

  @override
  Future<List<Map<String, dynamic>>> getEvents({String? issueId}) async => const [];

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => myRecordsPayload;

  @override
  Future<Map<String, dynamic>> getPresskit(String issueId) async => {
        'issue': {'id': issueId, 'title': 'حکمرانی آب', 'title_fa': 'حکمرانی آب', 'commission_name': 'آب'},
        'background_summary': 'خلاصه',
        'verified_statistics': const [],
        'key_controversy_points': const [],
      };

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async => {
        'issue_id': issueId,
        'issue_title': 'حکمرانی آب',
        'pipeline_steps': const [],
        'records_summary': const {'total_submitted': 2, 'total_approved': 1},
      };
}

void main() {
  group('Parlink Sharaf Step 5 Home Screen Live Wiring Tests', () {
    testWidgets('1. Connects continue work, real quests, live events, and removes demo labels', (tester) async {
      tester.view.physicalSize = const Size(900, 1900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeHomeStep5Repo();
      final authCubit = SharafAuthCubit(repo)
        ..emit(SharafAuthenticated(user: repo.user, role: SharafRole.findById('university_prof')));
      final homeCubit = SharafHomeCubit(repo);
      addTearDown(() {
        authCubit.close();
        homeCubit.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SharafAuthCubit>.value(value: authCubit),
            BlocProvider<SharafHomeCubit>.value(value: homeCubit),
          ],
          child: MaterialApp(
            home: SharafHomeScreen(
              isStandalone: false,
              repository: repo,
            ),
          ),
        ),
      );
      await homeCubit.loadDashboardData();
      await tester.pumpAndSettle();

      // هیچ برچسب دمو/نمونه وجود ندارد
      expect(find.text('هوش مصنوعیِ نمونه'), findsNothing);
      expect(find.text('دفتر نمونه'), findsNothing);
      expect(find.textContaining('برنامهٔ نمونه'), findsNothing);
      expect(find.textContaining('سه‌شنبهٔ نمونه'), findsNothing);
      expect(find.text('دفتر نماینده'), findsOneWidget);

      // امتیاز زنده و گام‌های واقعی همراهی از سرور
      expect(find.text('35 امتیاز مسیر'), findsOneWidget);
      expect(find.text('2 از 5 قدم همراهی'), findsOneWidget);
      expect(find.text('گام بعدی: ثبت اولین پیشنهاد یا گزارش تخصصی'), findsOneWidget);

      // رویداد زنده و جلسه استماع
      expect(find.text('نشست تخصصی دانشگاهیان'), findsOneWidget);
      expect(find.text('از شواهد علمی تا طرح جامع آب'), findsOneWidget);
      expect(find.text('سه‌شنبه‌ها · ساعت ۱۸:۳۰ · میز شرف'), findsOneWidget);

      // کارت زنده ادامه کارهای من + باز کردن فرم برای پیش‌نویس ناتمام
      expect(find.text('پیش‌نویس ذخیره شده'), findsOneWidget);
      expect(find.text('گزارش ناتمام بازچرخانی پساب شهری'), findsOneWidget);
      expect(find.text('1 پیش‌نویس'), findsOneWidget);
      expect(find.text('2 دعوت باز'), findsOneWidget);

      await tester.ensureVisible(find.text('دیدن برنامه و موضوع‌ها ←'));
      await tester.tap(find.text('دیدن برنامه و موضوع‌ها ←'));
      await tester.pumpAndSettle();
      expect(find.text('بررسی یافته‌های پژوهشی برای کمیسیون کشاورزی'), findsOneWidget);
      Navigator.pop(tester.element(find.text('بررسی یافته‌های پژوهشی برای کمیسیون کشاورزی')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('گزارش ناتمام بازچرخانی پساب شهری'));
      await tester.tap(find.text('گزارش ناتمام بازچرخانی پساب شهری'));
      await tester.pumpAndSettle();
      expect(find.byType(SharafFormScreen), findsOneWidget);
    });

    testWidgets('2. Routes role-specific feature tiles directly for press_rep and mp_rep', (tester) async {
      tester.view.physicalSize = const Size(900, 1900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final pressRepo = _FakeHomeStep5Repo()
        ..user = const SharafUserModel(
          id: 50,
          phone: '09120000050',
          roleId: 'press_rep',
          fullName: 'نازنین مرادی',
        )
        ..overviewPayload = const {};

      final pressAuth = SharafAuthCubit(pressRepo)
        ..emit(SharafAuthenticated(user: pressRepo.user, role: SharafRole.findById('press_rep')));
      final pressHome = SharafHomeCubit(pressRepo);
      addTearDown(() {
        pressAuth.close();
        pressHome.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SharafAuthCubit>.value(value: pressAuth),
            BlocProvider<SharafHomeCubit>.value(value: pressHome),
          ],
          child: MaterialApp(
            home: SharafHomeScreen(isStandalone: false, repository: pressRepo),
          ),
        ),
      );
      await pressHome.loadDashboardData();
      await tester.pumpAndSettle();

      // امتیاز واقعی 0 نمایش داده می‌شود و 10 جعلی نشان داده نمی‌شود
      expect(find.text('0 امتیاز مسیر'), findsOneWidget);
      expect(find.text('10 امتیاز مسیر'), findsNothing);

      await tester.tap(find.text('بستهٔ رسانه‌ای'));
      await tester.pumpAndSettle();
      expect(find.byType(SharafPresskitScreen), findsOneWidget);
      Navigator.pop(tester.element(find.byType(SharafPresskitScreen)));
      await tester.pumpAndSettle();

      // بررسی نقش نماینده مجلس (mp_rep)
      final mpRepo = _FakeHomeStep5Repo()
        ..user = const SharafUserModel(
          id: 51,
          phone: '09120000051',
          roleId: 'mp_rep',
          fullName: 'دکتر علی حسینی',
        )
        ..overviewPayload = const {};

      final mpAuth = SharafAuthCubit(mpRepo)
        ..emit(SharafAuthenticated(user: mpRepo.user, role: SharafRole.findById('mp_rep')));
      final mpHome = SharafHomeCubit(mpRepo);
      addTearDown(() {
        mpAuth.close();
        mpHome.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SharafAuthCubit>.value(value: mpAuth),
            BlocProvider<SharafHomeCubit>.value(value: mpHome),
          ],
          child: MaterialApp(
            home: SharafHomeScreen(isStandalone: false, repository: mpRepo),
          ),
        ),
      );
      await mpHome.loadDashboardData();
      await tester.pumpAndSettle();

      await tester.tap(find.text('استعلام نظارتی'));
      await tester.pumpAndSettle();
      expect(find.byType(SharafParliamentBridgeScreen), findsOneWidget);
    });
  });
}
