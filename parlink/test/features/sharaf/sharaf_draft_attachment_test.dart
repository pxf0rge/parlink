import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_record_card.dart';

class _DraftTestRepo implements SharafRepository {
  final List<SharafRecordModel> stored = [];

  @override
  Future<SharafUserModel?> getCachedUser() async => const SharafUserModel(
        id: 1,
        phone: '09120000001',
        roleId: 'student',
        fullName: 'سارا رضایی',
      );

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
    final rec = SharafRecordModel(
      id: 'rec_${stored.length + 1}',
      userId: 1,
      issueId: issueId,
      kind: kind,
      title: title,
      fieldsData: Map<String, dynamic>.from(fields),
      visibility: visibility == 'draft' ? 'group_only' : visibility,
      status: normalizedStatus,
      createdAt: DateTime(2026, 11, 25),
      updatedAt: DateTime(2026, 11, 25),
    );
    stored.add(rec);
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
    final idx = stored.indexWhere((r) => r.id == recordId);
    final prev = idx >= 0 ? stored[idx] : null;
    if (prev != null && !prev.canEdit) {
      throw Exception('این مورد پس از ارسال قابل ویرایش نیست.');
    }
    final nextStatus = (status == 'draft' || visibility == 'draft')
        ? 'draft'
        : (status ?? 'submitted');
    final nextVisibility = visibility == 'draft'
        ? 'group_only'
        : (visibility ?? prev?.visibility ?? 'group_only');
    final updated = SharafRecordModel(
      id: recordId,
      userId: 1,
      issueId: prev?.issueId ?? 'water',
      kind: prev?.kind ?? 'assignment',
      title: title,
      fieldsData: Map<String, dynamic>.from(fields),
      visibility: nextVisibility,
      version: prev?.isReviseRequested == true ? (prev!.version + 1) : 1,
      status: nextStatus,
      createdAt: prev?.createdAt ?? DateTime(2026, 11, 25),
      updatedAt: DateTime(2026, 11, 25),
    );
    if (idx >= 0) {
      stored[idx] = updated;
    } else {
      stored.add(updated);
    }
    return updated;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Sharaf draft, post-submit edit lock & attachment lifecycle tests', () {
    testWidgets('Draft save allows partial form, edit, then final group submission', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _DraftTestRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => SharafAuthCubit(repo)..checkAuth(),
            child: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => SharafFormScreen(
                            kind: 'assignment',
                            issueId: 'water',
                            returnToPreviousOnSubmit: true,
                            repository: repo,
                          ),
                        ),
                      );
                    },
                    child: const Text('شروع'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('شروع'));
      await tester.pumpAndSettle();

      // Enter only title, leave other fields blank
      await tester.enterText(find.byType(TextFormField).first, 'پیش‌نویس اول دانشجو');
      await tester.pump();

      // Switch visibility dropdown to 'draft'
      final visDropdown = find.byType(DropdownButtonFormField<String>).last;
      await tester.ensureVisible(visDropdown);
      await tester.tap(visDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ذخیره پیش‌نویس (فعلاً ارسال نشود)').last);
      await tester.pumpAndSettle();

      expect(find.text('ذخیره پیش‌نویس'), findsOneWidget);
      await tester.ensureVisible(find.text('ذخیره پیش‌نویس'));
      await tester.tap(find.text('ذخیره پیش‌نویس'));
      await tester.pumpAndSettle();

      expect(repo.stored.length, 1);
      final draft = repo.stored.first;
      expect(draft.status, 'draft');
      expect(draft.isDraft, isTrue);
      expect(draft.canEdit, isTrue);

      // Re-open the draft for editing & switch to 'فقط مسئول بررسی و گروه مربوط'
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => SharafAuthCubit(repo)..checkAuth(),
            child: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => SharafFormScreen(
                            editingRecord: draft,
                            issueId: 'water',
                            returnToPreviousOnSubmit: true,
                            repository: repo,
                          ),
                        ),
                      );
                    },
                    child: const Text('ادامه پیش‌نویس'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ادامه پیش‌نویس'));
      await tester.pumpAndSettle();

      expect(find.text('ذخیره پیش‌نویس'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));

      // Fill required body fields before final send
      await tester.enterText(find.byType(TextFormField).at(1), 'یافته‌های تکمیل‌شده دانشجو');
      await tester.enterText(find.byType(TextFormField).at(2), 'آیا پایش مستمر انجام می‌شود؟');

      final editDropdown = find.byType(DropdownButtonFormField<String>).last;
      await tester.ensureVisible(editDropdown);
      await tester.tap(editDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('فقط مسئول بررسی و گروه مربوط').last);
      await tester.pumpAndSettle();

      expect(find.text('ارسال نهایی به گروه'), findsOneWidget);
      await tester.ensureVisible(find.text('ارسال نهایی به گروه'));
      await tester.tap(find.text('ارسال نهایی به گروه'));
      await tester.pumpAndSettle();

      expect(repo.stored.length, 1);
      final submitted = repo.stored.first;
      expect(submitted.status, 'submitted');
      expect(submitted.visibility, 'group_only');
      expect(submitted.canEdit, isFalse);
    });

    testWidgets('Submitted record is locked in form until revise_requested', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _DraftTestRepo();
      final submittedRec = SharafRecordModel(
        id: 'rec_locked',
        userId: 1,
        issueId: 'water',
        kind: 'assignment',
        title: 'گزارش قفل‌شده',
        fieldsData: const {'summary': 'خلاصه', 'question': 'سوال'},
        status: 'submitted',
        createdAt: DateTime(2026, 11, 25),
        updatedAt: DateTime(2026, 11, 25),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => SharafAuthCubit(repo)..checkAuth(),
            child: SharafFormScreen(
              editingRecord: submittedRec,
              issueId: 'water',
              repository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('فقط در صورت ثبت درخواست اصلاح'), findsOneWidget);
      expect(find.text('ارسال‌شده · منتظر بررسی گروه'), findsOneWidget);
      final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton).last);
      expect(btn.onPressed, isNull);

      // Now open with status == 'revise_requested' -> unlocked & draft option hidden
      final reviseRec = SharafRecordModel(
        id: 'rec_revise',
        userId: 1,
        issueId: 'water',
        kind: 'assignment',
        title: 'گزارش نیازمند اصلاح',
        fieldsData: const {'summary': 'خلاصه', 'question': 'سوال'},
        status: 'revise_requested',
        feedbacks: [
          SharafFeedbackItem(
            id: 1,
            reviewerRole: 'دبیر گروه',
            authorName: 'داور',
            decision: 'revision_requested',
            feedbackText: 'نیاز به تکمیل آمار است.',
            createdAt: DateTime(2026, 11, 25),
          ),
        ],
        createdAt: DateTime(2026, 11, 25),
        updatedAt: DateTime(2026, 11, 25),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => SharafAuthCubit(repo)..checkAuth(),
            child: SharafFormScreen(
              editingRecord: reviseRec,
              issueId: 'water',
              repository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('نیاز به تکمیل آمار است.'), findsOneWidget);
      expect(find.text('ارسال نسخهٔ اصلاح‌شده'), findsOneWidget);
      expect(find.text('ذخیره پیش‌نویس (فعلاً ارسال نشود)'), findsNothing);
    });

    testWidgets('SharafRecordCard displays attachments, draft edit CTA, and locks submitted items', (tester) async {
      final draftWithAttachment = SharafRecordModel(
        id: 'rec_d1',
        userId: 1,
        issueId: 'water',
        issueTitle: 'حکمرانی آب',
        kind: 'assignment',
        title: 'پاسخ پیش‌نویس با پیوست',
        status: 'draft',
        fieldsData: const {
          'attachment_url': '/parlink_backend/storage/uploads/doc_1.pdf',
          'attachment_name': 'ضمائم_پژوهش.pdf',
          'attachment_size': 51200,
        },
        createdAt: DateTime(2026, 11, 25),
        updatedAt: DateTime(2026, 11, 25),
      );
      final submittedWithAttachment = SharafRecordModel(
        id: 'rec_s1',
        userId: 1,
        issueId: 'water',
        issueTitle: 'حکمرانی آب',
        kind: 'assignment',
        title: 'پاسخ ارسال‌شده با پیوست',
        status: 'submitted',
        fieldsData: const {
          'attachment_url': '/parlink_backend/storage/uploads/img_1.png',
          'attachment_name': 'نقشه_محل.png',
          'attachment_size': 20480,
        },
        createdAt: DateTime(2026, 11, 25),
        updatedAt: DateTime(2026, 11, 25),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SharafRecordCard(record: draftWithAttachment),
                SharafRecordCard(record: submittedWithAttachment),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('پیش‌نویس · ارسال‌نشده'), findsOneWidget);
      expect(find.text('ارسال‌شده به دبیرخانه'), findsOneWidget);
      expect(find.text('ضمائم_پژوهش.pdf'), findsOneWidget);
      expect(find.text('نقشه_محل.png'), findsOneWidget);
      expect(find.text('مشاهده'), findsNWidgets(2));
      expect(find.text('ویرایش پیش‌نویس و ارسال'), findsOneWidget);
      expect(find.text('ویرایش و ارسال نسخه اصلاح‌شده'), findsNothing);

      // Tap document attachment opens document preview dialog
      await tester.tap(find.text('ضمائم_پژوهش.pdf'));
      await tester.pumpAndSettle();
      expect(find.text('فایل پیوست فعالیت'), findsOneWidget);
      expect(find.text('دریافت و ذخیره فایل'), findsOneWidget);
    });

    test('SharafAttachmentTile URL resolution and SharafApiClient.uploadFile error handling', () async {
      expect(
        SharafAttachmentTile.resolveUrl('/parlink_backend/storage/uploads/a.png'),
        'https://parlinkapp.ir/parlink_backend/storage/uploads/a.png',
      );
      expect(
        SharafAttachmentTile.resolveUrl('https://parlinkapp.ir/parlink_backend/storage/uploads/b.pdf'),
        'https://parlinkapp.ir/parlink_backend/storage/uploads/b.pdf',
      );
      expect(
        SharafAttachmentTile.isImageAttachment(name: 'photo.WEBP'),
        isTrue,
      );
      expect(
        SharafAttachmentTile.isImageAttachment(name: 'report.pdf'),
        isFalse,
      );

      final okClient = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'url': '/parlink_backend/storage/uploads/uploaded_1.pdf',
            'file_name': 'uploaded_1.pdf',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final apiOk = SharafApiClient(client: okClient);
      final res = await apiOk.uploadFile(Uint8List.fromList([1, 2, 3]), 'test.pdf');
      expect(res['url'], '/parlink_backend/storage/uploads/uploaded_1.pdf');

      final badHtmlClient = MockClient((_) async => http.Response('<html>502</html>', 502));
      final apiBad = SharafApiClient(client: badHtmlClient);
      await expectLater(
        () => apiBad.uploadFile(Uint8List.fromList([1, 2]), 'test.pdf'),
        throwsA(isA<SharafApiException>()),
      );

      final emptyUrlClient = MockClient(
        (_) async => http.Response('{"success":true,"url":""}', 200),
      );
      final apiEmpty = SharafApiClient(client: emptyUrlClient);
      await expectLater(
        () => apiEmpty.uploadFile(Uint8List.fromList([1, 2]), 'test.pdf'),
        throwsA(isA<SharafApiException>()),
      );
    });
  });
}
