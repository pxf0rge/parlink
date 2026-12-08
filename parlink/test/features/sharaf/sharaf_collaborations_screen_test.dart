import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';

class MockSharafRepoForCollab implements SharafRepository {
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

  List<SharafRecordModel> myRecords = [
    SharafRecordModel(
      id: 'rec_1',
      userId: 1,
      issueId: 'water',
      issueTitle: 'کاهش هدررفت آب در شهرستان نمونه',
      kind: 'research',
      title: 'بررسی داده‌های هدررفت آب در دشت مرکزی',
      version: 1,
      status: 'submitted',
      visibility: 'group_only',
      fieldsData: const {
        'title': 'بررسی داده‌های هدررفت آب در دشت مرکزی',
        'summary': 'خلاصه بررسی میدانی آب.',
        'attachment_url': '/parlink_backend/storage/uploads/report.pdf',
        'attachment_name': 'گزارش_میدانی.pdf',
        'attachment_size': 2048,
      },
      createdAt: DateTime(2026, 11, 20),
      updatedAt: DateTime(2026, 11, 20),
    ),
    SharafRecordModel(
      id: 'rec_draft',
      userId: 1,
      issueId: 'water',
      issueTitle: 'کاهش هدررفت آب در شهرستان نمونه',
      kind: 'assignment',
      title: 'پیش‌نویس گزارش دانشجویی',
      version: 1,
      status: 'draft',
      visibility: 'group_only',
      fieldsData: const {'summary': 'متن پیش‌نویس'},
      createdAt: DateTime(2026, 11, 21),
      updatedAt: DateTime(2026, 11, 21),
    ),
    SharafRecordModel(
      id: 'rec_revise',
      userId: 1,
      issueId: 'water',
      issueTitle: 'کاهش هدررفت آب در شهرستان نمونه',
      kind: 'assignment',
      title: 'گزارش نیازمند اصلاح',
      version: 1,
      status: 'revise_requested',
      visibility: 'group_only',
      fieldsData: const {'summary': 'نیاز به تکمیل مستندات'},
      feedbacks: [
        SharafFeedbackItem(
          id: 50,
          reviewerRole: 'دبیر گروه',
          authorName: 'راهبر',
          decision: 'revision_requested',
          feedbackText: 'لطفاً فایل پیوست را نیز اضافه کنید.',
          createdAt: DateTime(2026, 11, 22),
        ),
      ],
      createdAt: DateTime(2026, 11, 22),
      updatedAt: DateTime(2026, 11, 22),
    ),
    SharafRecordModel(
      id: 'rec_2',
      userId: 1,
      issueId: 'water',
      issueTitle: 'کاهش هدررفت آب در شهرستان نمونه',
      kind: 'research',
      title: 'پیشنهاد نظام بازچرخانی پساب صنعتی',
      version: 2,
      status: 'approved',
      visibility: 'group_only',
      fieldsData: const {'summary': 'تأیید‌شده'},
      createdAt: DateTime(2026, 11, 18),
      updatedAt: DateTime(2026, 11, 19),
    ),
  ];
  bool failRecords = false;

  @override
  Future<SharafUserModel?> getCachedUser() async => user;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => user;

  @override
  Future<List<SharafIssueModel>> getStrategicIssues() async => SharafIssueModel.defaultDemoIssues;

  @override
  Future<List<SharafRecordModel>> getMyRecords() async {
    if (failRecords) {
      throw Exception('Network error');
    }
    return myRecords;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SharafCollaborationsScreen renders real records and enforces edit rules', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockRepo = MockSharafRepoForCollab();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafCollaborationsScreen(repository: mockRepo),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('همکاری‌های من'), findsOneWidget);
    expect(find.text('ارسال‌های من'), findsOneWidget);
    expect(find.text('بررسی داده‌های هدررفت آب در دشت مرکزی'), findsOneWidget);
    expect(find.text('پیش‌نویس گزارش دانشجویی'), findsOneWidget);
    expect(find.text('گزارش نیازمند اصلاح'), findsOneWidget);
    expect(find.text('پیشنهاد نظام بازچرخانی پساب صنعتی'), findsOneWidget);

    expect(find.text('پیش‌نویس · ارسال‌نشده'), findsOneWidget);
    expect(find.text('در انتظار بررسی'), findsOneWidget);
    expect(find.text('نیازمند اصلاح'), findsWidgets);
    expect(find.text('مشارکت تأییدشده'), findsOneWidget);
    expect(find.text('فعالیت دانشجویی'), findsNWidgets(2));
    expect(find.byIcon(Icons.attach_file_rounded), findsOneWidget);

    // Submitted record: locked (no demo actions, no edit button), attachment visible
    await tester.tap(find.text('بررسی داده‌های هدررفت آب در دشت مرکزی'));
    await tester.pumpAndSettle();

    expect(find.text('شرح و یافتهٔ اصلی:'), findsOneWidget);
    expect(find.text('گزارش_میدانی.pdf'), findsOneWidget);
    expect(find.text('دیدن پاسخ نمونه در دمو:'), findsNothing);
    expect(find.text('اصلاح و ارسال دوباره'), findsNothing);
    expect(find.textContaining('قفل شده است'), findsOneWidget);

    // Dismiss sheet by tapping barrier
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Draft record: editable!
    await tester.tap(find.text('پیش‌نویس گزارش دانشجویی'));
    await tester.pumpAndSettle();
    expect(find.text('ویرایش پیش‌نویس و ارسال'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

                    // Revise-requested record: editable for revision!
    await tester.tap(find.text('گزارش نیازمند اصلاح'));
    await tester.pumpAndSettle();
    expect(find.text('اصلاح و ارسال دوباره'), findsOneWidget);
    expect(find.text('لطفاً فایل پیوست را نیز اضافه کنید.'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('به همراهی بیشتری نیاز دارید؟'), findsOneWidget);
    expect(find.text('درخواست همکاری یا شتاب‌دهی'), findsOneWidget);
  });

  testWidgets('SharafCollaborationsScreen renders real empty and error states', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockRepo = MockSharafRepoForCollab()..failRecords = true;

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafCollaborationsScreen(repository: mockRepo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('امکان دریافت سوابق ارسال از سرور فراهم نشد.'), findsOneWidget);
    expect(find.text('تلاش مجدد'), findsOneWidget);

    // Recover with empty list
    mockRepo.failRecords = false;
    mockRepo.myRecords = [];
    await tester.ensureVisible(find.text('تلاش مجدد'));
    await tester.tap(find.text('تلاش مجدد'));
    await tester.pumpAndSettle();

    expect(find.text('هنوز چیزی ارسال نکرده‌اید'), findsOneWidget);
  });

  testWidgets('SharafCollaborationsScreen connects real HTTP invitations, collaborations and support request flow',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    String joinStatus = 'none';
    final records = <Map<String, dynamic>>[];

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/api/sharaf/auth/me')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'user': {
                'id': 10,
                'phone': '09120000010',
                'role_id': 'young_innovator',
                'full_name': 'کیان فرهمند',
              }
            }
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/invitations/my')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 9,
                'issue_id': 'innovation',
                'issue_title': 'موانع اجرای راهکارهای نوآورانه',
                'commission_name': 'فناوری و کسب‌وکار',
                'target_role_id': 'innovation',
                'title_fa': 'فراخوان طراحی پایلوت راهکارهای فناورانه',
                'task_description_fa': 'ارائه پیشنهاد اجرای آزمایشی در مقیاس محدود.',
                'required_skills': 'فناوری، ارزیابی، مدیریت',
                'timeframe_fa': 'دو هفته پس از تشکیل گروه',
                'status': 'open',
                'user_join_status': joinStatus,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/collaborations/my')) {
        final list = joinStatus == 'accepted'
            ? [
                {
                  'id': 55,
                  'issue_id': 'innovation',
                  'issue_title': 'موانع اجرای راهکارهای نوآورانه',
                  'commission_name': 'فناوری و کسب‌وکار',
                  'join_status': 'accepted',
                  'workgroups': [
                    {'id': 8, 'name_fa': 'کارگروه سندباکس فناوری', 'lead_name': 'مهندس تابش'}
                  ],
                }
              ]
            : <Map<String, dynamic>>[];
        return http.Response(
          jsonEncode({'success': true, 'data': list}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/invitations/9/respond')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        joinStatus = body['action'] == 'accept' ? 'accepted' : 'declined';
        return http.Response(
          jsonEncode({'success': true, 'join_status': joinStatus, 'issue_id': 'innovation'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/records/my')) {
        return http.Response(
          jsonEncode({'success': true, 'data': records}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/issues/innovation')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'issue': {
                'id': 'innovation',
                'title_fa': 'موانع اجرای راهکارهای نوآورانه',
                'commission_name': 'فناوری و کسب‌وکار',
              },
              'workgroups': [
                {'id': 8, 'issue_id': 'innovation', 'name_fa': 'کارگروه سندباکس فناوری', 'lead_name': 'مهندس تابش'}
              ],
              'invitations': [],
              'user_join_status': joinStatus,
            }
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/workspace/innovation/messages')) {
        return http.Response(
          jsonEncode({'success': true, 'data': []}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (path.endsWith('/api/sharaf/records') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final rec = {
          'id': 'rec_sup_1',
          'user_id': 10,
          'issue_id': 'water',
          'issue_title': 'حکمرانی آب',
          'kind': body['kind'],
          'title': body['title'],
          'version': 1,
          'status': 'submitted',
          'visibility': body['visibility'] ?? 'group_only',
          'fields_data': body['fields'] ?? {},
          'feedbacks': [],
          'created_at': '2026-11-25T17:00:00',
          'updated_at': '2026-11-25T17:00:00',
        };
        records.add(rec);
        return http.Response(
          jsonEncode({'success': true, 'data': {'record': rec}}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{"success":false,"message":"not found"}', 404);
    });

    final repo = SharafRepositoryImpl(apiClient: SharafApiClient(client: mockHttp));
    SharedPreferences.setMockInitialValues({'sharaf_auth_token': 'test_jwt'});

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(repo)..checkAuth(),
          child: SharafCollaborationsScreen(repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هنوز همکاری فعالی ندارید'), findsOneWidget);
    expect(find.text('فراخوان طراحی پایلوت راهکارهای فناورانه'), findsOneWidget);
    expect(find.text('هنوز چیزی ارسال نکرده‌اید'), findsOneWidget);
    expect(find.text('درخواست همکاری یا شتاب‌دهی'), findsOneWidget);

    // Open support form, submit request, verify new record shows in ارسال‌های من
    await tester.ensureVisible(find.text('درخواست همکاری یا شتاب‌دهی'));
    await tester.tap(find.text('درخواست همکاری یا شتاب‌دهی'));
    await tester.pumpAndSettle();

    expect(find.text('ثبت درخواست'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'پایلوت حسگر هوشمند انرژی');
    await tester.enterText(fields.at(1), 'نیاز به پایلوت آزمایشی در یک شهرک صنعتی داریم.');
    await tester.enterText(fields.at(2), 'نمونه اولیه آزمایشگاهی آماده است.');
    await tester.ensureVisible(find.text('ثبت درخواست'));
    await tester.tap(find.text('ثبت درخواست'));
    await tester.pumpAndSettle();

    expect(find.text('پایلوت حسگر هوشمند انرژی'), findsOneWidget);
    expect(find.text('درخواست همکاری یا شتاب‌دهی'), findsNWidgets(2)); // subtitle label + CTA button

    // Accept formal invitation -> opens SharafWorkspaceScreen for innovation
    await tester.ensureVisible(find.text('دعوت را می‌پذیرم'));
    await tester.tap(find.text('دعوت را می‌پذیرم'));
    await tester.pumpAndSettle();

    expect(joinStatus, equals('accepted'));
    expect(find.byType(SharafWorkspaceScreen), findsOneWidget);
  });
}
