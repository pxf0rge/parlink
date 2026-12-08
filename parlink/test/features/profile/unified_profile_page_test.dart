import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/home/data/home_repository.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';
import 'package:parlink/features/profile/data/profile_repository.dart';
import 'package:parlink/features/profile/domain/models/user_profile.dart';
import 'package:parlink/features/profile/presentation/pages/profile_page.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issues_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_perspective_switch.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_sections.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_top_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_user_avatar.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart'
    as rep_store;

class _FakeProfileRepository extends Fake implements ProfileRepository {
  _FakeProfileRepository(this.profile);

  UserProfile profile;

  @override
  Future<UserProfile> fetchProfile() async => profile;
}

class _FakeHomeRepository extends Fake implements HomeRepository {
  _FakeHomeRepository();

  final int pointsBalance = 250;
  final int badgeCount = 3;
  final int lifetimeEarned = 400;

  @override
  Future<HomePayload> fetchHome() async {
    return HomePayload(
      profile: const UserProfileSummary(
        userName: 'کاربر تست',
        profileCompletionPercentage: 70,
        badgeTitle: 'تهران',
        badgeIcon: Icons.verified_outlined,
      ),
      banners: const [],
      quickAccess: const [],
      civicUpdates: const [],
      feedPreferences: const FeedPreferences(
        showSessions: true,
        showLaws: true,
        showRepActivity: true,
        showHotSuggestions: true,
      ),
      lawGameTeaser: const LawGameTeaser(
        title: 'قانون روز',
        description: '',
        ctaText: 'شروع',
        route: 'law_game',
        available: false,
      ),
      pointsBalance: pointsBalance,
      badgeCount: badgeCount,
      lifetimeEarned: lifetimeEarned,
    );
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  @override
  Future<void> logout() async {}
}

class _FakeSharafRepository extends Fake implements SharafRepository {
  _FakeSharafRepository({this.cachedUser});

  SharafUserModel? cachedUser;
  String? lastViewer;

  final List<Map<String, dynamic>> _works = [
    {
      'id': 1,
      'title': 'طرح ملی پایش آب',
      'work_type': 'پژوهش سیاستی',
      'summary': 'تحلیل مصارف صنعتی و کشاورزی',
      'result': 'کاهش ۲۰ درصدی تلفات',
      'role_contribution': 'مجری طرح',
      'audience': 'all',
    },
    {
      'id': 2,
      'title': 'گزارش محرمانه کمیسیون',
      'work_type': 'گزارش نظارتی',
      'summary': 'فقط قابل مشاهده برای نماینده و مالک',
      'audience': 'rep',
    },
  ];

  final List<Map<String, dynamic>> _posts = [
    {
      'id': 10,
      'title': 'یادداشت عمومی بهره‌وری انرژی',
      'format': 'یادداشت',
      'body': 'متن عمومی یادداشت.',
      'audience': 'all',
      'likes_count': 7,
    },
    {
      'id': 11,
      'title': 'یادداشت اختصاصی نماینده',
      'format': 'گزارش تحلیلی',
      'body': 'متن محدود به نماینده.',
      'audience': 'rep',
      'likes_count': 2,
    },
  ];

  @override
  Future<SharafUserModel?> getCachedUser() async => cachedUser;

  @override
  Future<SharafUserModel> fetchCurrentUser() async {
    return cachedUser ??
        const SharafUserModel(
          id: 1,
          phone: '09120000000',
          roleId: 'specialist',
          fullName: 'کاربر شرف',
        );
  }

  @override
  Future<List<SharafNoticeModel>> getNotices() async => const [];

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => const [];

  @override
  Future<List<SharafRecordModel>> getMyRecords() async => const [];

  @override
  Future<Map<String, dynamic>> getParliamentPipeline(String issueId) async => {
        'steps': const [],
        'records_summary': const {
          'total_submitted': 14,
          'total_approved': 6,
        },
      };

  @override
  Future<Map<String, dynamic>> getGamificationOverview() async => {
        'impact_score': cachedUser?.impactScore ?? 0,
        'quests': const [],
      };

  @override
  Future<Map<String, dynamic>> getProfile(int userId, {String? viewer}) async {
    lastViewer = viewer;
    final effectiveViewer = viewer ?? 'owner';
    final works = effectiveViewer == 'peer'
        ? _works.where((w) => w['audience'] == 'all').toList()
        : _works;
    final posts = effectiveViewer == 'peer'
        ? _posts.where((p) => p['audience'] == 'all').toList()
        : _posts;

    final user = cachedUser;
    return {
      'user': {
        'id': user?.id ?? userId,
        'full_name': user?.fullName ?? '',
        'role_id': user?.roleId ?? 'specialist',
        'organization': user?.organization ?? '',
        'job_title': user?.title ?? '',
        'focus_area': user?.expertiseArea ?? '',
        'impact_score': user?.impactScore ?? 0,
        'privacy_settings': const {
          'about': true,
          'skills': true,
          'posts': true,
          'works': true,
          'available': true,
        },
      },
      'portfolio_works': works,
      'posts': posts,
      'contributions': const [],
      'badges': const [
        {
          'id': 'b1',
          'title_fa': 'نشان پژوهشگر',
          'description_fa': 'ثبت اولین پژوهش',
          'earned': true,
        },
      ],
    };
  }
}

Widget _wrapRtl(Widget child) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: child,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AppShellNav.tabRequest.value = null;
    AppShellNav.activeTab.value = AppShellNav.homeTab;
    rep_store.MockStore.instance.signOut();
  });

  group('Sharaf account navigation & unified ProfilePage', () {
    testWidgets(
      'Tapping account header in embedded SharafHomeScreen routes to main AppShell profile tab and renders only one SharafTopHeader',
      (tester) async {
        final fakeSharaf = _FakeSharafRepository(
          cachedUser: const SharafUserModel(
            id: 5,
            phone: '09121234567',
            roleId: 'university_prof',
            fullName: 'دکتر سارا بهرامی',
            organization: 'دانشگاه صنعتی شریف',
            title: 'استاد سیاست‌گذاری',
          ),
        );
        final authCubit = SharafAuthCubit(fakeSharaf)
          ..emit(
            SharafAuthenticated(
              user: fakeSharaf.cachedUser!,
              role: SharafRole.findById('university_prof'),
            ),
          );
        final homeCubit = SharafHomeCubit(fakeSharaf);

        await tester.pumpWidget(
          _wrapRtl(
            MultiBlocProvider(
              providers: [
                BlocProvider<SharafAuthCubit>.value(value: authCubit),
                BlocProvider<SharafHomeCubit>.value(value: homeCubit),
              ],
              child: SharafHomeScreen(
                isStandalone: false,
                repository: fakeSharaf,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(SharafTopHeader), findsOneWidget);
        expect(find.text('سلام، دکتر سارا بهرامی'), findsOneWidget);

        await tester.tap(find.byType(SharafUserAvatar).first);
        await tester.pump();

        expect(AppShellNav.tabRequest.value, AppShellNav.profileTab);
      },
    );

    testWidgets(
      'Tapping Sharaf sections navigates to a new full-screen page without bottom navigation and places back arrow on the left',
      (tester) async {
        final fakeSharaf = _FakeSharafRepository(
          cachedUser: const SharafUserModel(
            id: 5,
            phone: '09121234567',
            roleId: 'university_prof',
            fullName: 'دکتر سارا بهرامی',
          ),
        );
        final authCubit = SharafAuthCubit(fakeSharaf)
          ..emit(
            SharafAuthenticated(
              user: fakeSharaf.cachedUser!,
              role: SharafRole.findById('university_prof'),
            ),
          );
        final homeCubit = SharafHomeCubit(fakeSharaf);
        const navKey = Key('parent_bottom_nav');

        await tester.pumpWidget(
          _wrapRtl(
            MultiBlocProvider(
              providers: [
                BlocProvider<SharafAuthCubit>.value(value: authCubit),
                BlocProvider<SharafHomeCubit>.value(value: homeCubit),
              ],
              child: Scaffold(
                body: SharafHomeScreen(
                  isStandalone: false,
                  repository: fakeSharaf,
                ),
                bottomNavigationBar: BottomNavigationBar(
                  key: navKey,
                  items: const [
                    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'خانه'),
                    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'حساب من'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(navKey).hitTestable(), findsOneWidget);
        expect(find.byType(SharafTopHeader).hitTestable(), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('مسائل مرتبط'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('مسائل مرتبط'));
        await tester.pumpAndSettle();

        expect(find.byType(SharafIssuesScreen), findsOneWidget);
        expect(find.byKey(navKey).hitTestable(), findsNothing);
        expect(find.byType(SharafTopHeader).hitTestable(), findsNothing);

        final titleFinder = find.text('مسائل مرتبط').last;
        final backIconFinder = find.byIcon(Icons.chevron_right).last;
        final titleBox = tester.getRect(titleFinder);
        final backBox = tester.getRect(backIconFinder);
        expect(backBox.center.dx, lessThan(titleBox.center.dx));

        await tester.tap(backIconFinder);
        await tester.pumpAndSettle();

        expect(find.byType(SharafIssuesScreen), findsNothing);
        expect(find.byKey(navKey).hitTestable(), findsOneWidget);
        expect(find.byType(SharafTopHeader).hitTestable(), findsOneWidget);

        // Verify همکاری‌های من, دستیار من, and مسیر تا مجلس also push above bottom nav with no top header and left back arrow.
        await tester.scrollUntilVisible(
          find.text('همکاری‌های من'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('همکاری‌های من'));
        await tester.pumpAndSettle();
        expect(find.byType(SharafCollaborationsScreen), findsOneWidget);
        expect(find.byKey(navKey).hitTestable(), findsNothing);
        expect(find.byType(SharafTopHeader).hitTestable(), findsNothing);
        expect(
          tester.getRect(find.byIcon(Icons.chevron_right).last).center.dx,
          lessThan(tester.getRect(find.text('همکاری‌های من').last).center.dx),
        );
        await tester.tap(find.byIcon(Icons.chevron_right).last);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('دستیار من'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('دستیار من'));
        await tester.pumpAndSettle();
        expect(find.byType(SharafAiStudioScreen), findsOneWidget);
        expect(find.byKey(navKey).hitTestable(), findsNothing);
        expect(find.byType(SharafTopHeader).hitTestable(), findsNothing);
        expect(
          tester.getRect(find.byIcon(Icons.chevron_right).last).center.dx,
          lessThan(tester.getRect(find.text('دستیار من').last).center.dx),
        );
        await tester.tap(find.byIcon(Icons.chevron_right).last);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('مسیر تا مجلس'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('مسیر تا مجلس'));
        await tester.pumpAndSettle();
        expect(find.byType(SharafParliamentBridgeScreen), findsOneWidget);
        expect(find.byKey(navKey).hitTestable(), findsNothing);
        expect(find.byType(SharafTopHeader).hitTestable(), findsNothing);
        expect(
          tester.getRect(find.byIcon(Icons.arrow_forward_ios_rounded).last).center.dx,
          lessThan(tester.getRect(find.text('مسیر تا مجلس').last).center.dx),
        );
        await tester.tap(find.byIcon(Icons.arrow_forward_ios_rounded).last);
        await tester.pumpAndSettle();

        expect(find.byKey(navKey).hitTestable(), findsOneWidget);
      },
    );

    testWidgets(
      'ProfilePage renders citizen view with join Sharaf card and citizen shortcuts',
      (tester) async {
        final profileRepo = _FakeProfileRepository(
          const UserProfile(
            id: 1,
            firstName: 'مریم',
            lastName: 'نوری',
            fullName: 'مریم نوری',
            phoneNumber: '09120001122',
            cityName: 'تهران',
            province: 'تهران',
            profileCompleted: false,
            profileCompletionPercentage: 70,
          ),
        );

        await tester.pumpWidget(
          _wrapRtl(
            ProfilePage(
              profileRepository: profileRepo,
              homeRepository: _FakeHomeRepository(),
              sharafRepository: _FakeSharafRepository(),
              authRepository: _FakeAuthRepository(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('حساب من'), findsOneWidget);
        expect(find.text('مریم نوری'), findsOneWidget);
        expect(find.text('شهروند · ۷۰٪ تکمیل'), findsOneWidget);
        expect(find.text('عضویت در پارلینک شرف'), findsOneWidget);
        expect(find.text('ثبت پیشنهاد'), findsOneWidget);
        expect(find.text('شبکه افراد'), findsOneWidget);
        expect(find.text('پیشنهادها'), findsOneWidget);
        expect(find.byType(SharafProfileCoverCard), findsNothing);
        expect(find.byType(SharafProfilePerspectiveSwitch), findsNothing);
      },
    );

    testWidgets(
      'ProfilePage renders merged Sharaf + Parlink sections for Sharaf role and filters restricted content in peer perspective',
      (tester) async {
        const sharafUser = SharafUserModel(
          id: 10,
          phone: '09121112233',
          roleId: 'academia',
          fullName: 'دکتر علیرضا رضایی',
          organization: 'دانشگاه تهران',
          title: 'دانشیار سیاست‌گذاری',
          expertiseArea: 'حکمرانی آب',
          impactScore: 85,
        );
        final profileRepo = _FakeProfileRepository(
          const UserProfile(
            id: 10,
            firstName: 'علیرضا',
            lastName: 'رضایی',
            fullName: 'دکتر علیرضا رضایی',
            phoneNumber: '09121112233',
            cityName: 'تهران',
            province: 'تهران',
            profileCompleted: true,
            profileCompletionPercentage: 100,
            sharafRoleId: 'academia',
            sharafRoleTitle: 'استاد و هیئت علمی دانشگاه',
          ),
        );
        final sharafRepo = _FakeSharafRepository(cachedUser: sharafUser);

        await tester.pumpWidget(
          _wrapRtl(
            ProfilePage(
              profileRepository: profileRepo,
              homeRepository: _FakeHomeRepository(),
              sharafRepository: sharafRepo,
              authRepository: _FakeAuthRepository(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SharafProfileCoverCard), findsOneWidget);
        expect(find.byType(SharafProfilePerspectiveSwitch), findsOneWidget);
        expect(find.text('استاد و هیئت علمی دانشگاه'), findsWidgets);
        expect(find.text('حوزه تمرکز: حکمرانی آب'), findsOneWidget);
        expect(find.text('عضویت در پارلینک شرف'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('طرح ملی پایش آب'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('طرح ملی پایش آب'), findsOneWidget);
        expect(find.text('گزارش محرمانه کمیسیون'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('مدیریت نمایه حرفه‌ای شرف'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('مدیریت نمایه حرفه‌ای شرف'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('خروج از حساب'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('خروج از حساب'), findsOneWidget);

        // Scroll back to perspective switch and switch to peer mode.
        await tester.scrollUntilVisible(
          find.text('دیدگاه عضو شبکه (همتا)'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('دیدگاه عضو شبکه (همتا)'));
        await tester.pumpAndSettle();

        expect(sharafRepo.lastViewer, 'peer');
        await tester.scrollUntilVisible(
          find.text('پیش‌نمایش نمایه از دید عضو شبکه (همتا)'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('پیش‌نمایش نمایه از دید عضو شبکه (همتا)'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('طرح ملی پایش آب'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('طرح ملی پایش آب'), findsOneWidget);
        expect(find.text('گزارش محرمانه کمیسیون'), findsNothing);
      },
    );

    testWidgets(
      'ProfilePage applies Student Privacy Shield for school role in non-owner perspective',
      (tester) async {
        const studentUser = SharafUserModel(
          id: 22,
          phone: '09123334455',
          roleId: 'school',
          fullName: 'امیرحسین مرادی',
          organization: 'دبیرستان علامه حلی',
          title: 'پژوهشگر دانش‌آموزی',
          expertiseArea: 'المپیاد محیط زیست',
        );
        final profileRepo = _FakeProfileRepository(
          const UserProfile(
            id: 22,
            firstName: 'امیرحسین',
            lastName: 'مرادی',
            fullName: 'امیرحسین مرادی',
            cityName: 'تهران',
            province: 'تهران',
            profileCompleted: true,
            profileCompletionPercentage: 100,
            sharafRoleId: 'school',
          ),
        );
        final sharafRepo = _FakeSharafRepository(cachedUser: studentUser);

        await tester.pumpWidget(
          _wrapRtl(
            ProfilePage(
              profileRepository: profileRepo,
              homeRepository: _FakeHomeRepository(),
              sharafRepository: sharafRepo,
              authRepository: _FakeAuthRepository(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('امیرحسین مرادی'), findsOneWidget);

        await tester.tap(find.text('دیدگاه عضو شبکه (همتا)'));
        await tester.pumpAndSettle();

        expect(
          find.text('امیرحسین (دانش‌آموز دوره متوسطه)'),
          findsOneWidget,
        );
        expect(find.text('امیرحسین مرادی'), findsNothing);
        expect(find.textContaining('دبیرستان علامه حلی'), findsNothing);
        expect(find.textContaining('مدرسه'), findsWidgets);
      },
    );

    testWidgets(
      'ProfilePage renders official role badge and legislative shortcuts for representative',
      (tester) async {
        final profileRepo = _FakeProfileRepository(
          const UserProfile(
            id: 30,
            firstName: 'حسین',
            lastName: 'حیدری',
            fullName: 'دکتر حسین حیدری',
            phoneNumber: '09124445566',
            role: 'representative',
            electoralDistrict: 'تهران',
            representationPeriod: 'دوره دوازدهم',
            profileCompleted: true,
            profileCompletionPercentage: 100,
          ),
        );

        await tester.pumpWidget(
          _wrapRtl(
            ProfilePage(
              profileRepository: profileRepo,
              homeRepository: _FakeHomeRepository(),
              sharafRepository: _FakeSharafRepository(),
              authRepository: _FakeAuthRepository(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('نماینده'), findsOneWidget);
        expect(find.text('نماینده مجلس شورای اسلامی'), findsOneWidget);
        expect(find.text('پل تقنینی مجلس'), findsOneWidget);
        expect(find.text('عضویت در پارلینک شرف'), findsNothing);
      },
    );
  });
}
