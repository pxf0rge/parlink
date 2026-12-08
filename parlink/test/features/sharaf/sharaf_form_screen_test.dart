import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';

class MockSharafRepoForForm implements SharafRepository {
  final List<SharafRecordModel> records = [];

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

  @override
  Future<SharafUserModel?> getCachedUser() async => user;

  @override
  Future<SharafUserModel> fetchCurrentUser() async => user;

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
    final normalizedVisibility =
        visibility == 'draft' ? 'group_only' : visibility;
    final rec = SharafRecordModel(
      id: 'rec-${records.length + 1}',
      userId: 1,
      issueId: issueId,
      kind: kind,
      title: title,
      fieldsData: Map<String, dynamic>.from(fields),
      visibility: normalizedVisibility,
      status: normalizedStatus,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    records.add(rec);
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
    final idx = records.indexWhere((r) => r.id == recordId);
    final prev = idx >= 0 ? records[idx] : null;
    if (prev != null && !prev.canEdit) {
      throw Exception('این مورد پس از ارسال قابل ویرایش نیست.');
    }
    final nextStatus = (status == 'draft' || visibility == 'draft')
        ? 'draft'
        : (status ?? 'submitted');
    final nextVisibility = visibility == 'draft'
        ? 'group_only'
        : (visibility ?? prev?.visibility ?? 'group_only');
    final nextVersion =
        (prev != null && prev.status == 'draft' && nextStatus == 'draft')
            ? prev.version
            : (prev?.version ?? 1) + (prev?.isReviseRequested == true ? 1 : 0);
    final updated = SharafRecordModel(
      id: recordId,
      userId: prev?.userId ?? 1,
      issueId: prev?.issueId ?? 'water',
      kind: prev?.kind ?? 'research',
      title: title,
      fieldsData: Map<String, dynamic>.from(fields),
      visibility: nextVisibility,
      version: nextVersion,
      status: nextStatus,
      createdAt: prev?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    if (idx >= 0) {
      records[idx] = updated;
    } else {
      records.add(updated);
    }
    return updated;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('SharafFormScreen renders exact Research UI matching design and demo', (tester) async {
    final mockRepo = MockSharafRepoForForm();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafFormScreen(
            kind: 'research',
            repository: mockRepo,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // ۱. اپ‌بار شرف در صفحات فرعی نمایش داده نمی‌شود
    expect(find.text('پارلینک'), findsNothing);
    expect(find.text('شرف'), findsNothing);

    // ۲. بررسی خط بازگشت (Backline) با دکمه بازگشت و عنوان معرفی پژوهش
    expect(find.text('معرفی پژوهش'), findsWidgets); // در هدر بازگشت و در بنر بصری
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);

    // ۳. بررسی بنر بصری (Page Visual)
    expect(find.text('از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است'), findsOneWidget);

    // ۴. بررسی متن توضیح ابتدای فرم
    expect(find.text('خلاصهٔ مرتبط کافی است. این معرفی، ابتدا در سابقهٔ شما ثبت می‌شود.'), findsOneWidget);

    // ۵. بررسی عنوان فیلدها و راهنماهای کوتاه (Field Hints)
    expect(find.text('عنوان پژوهش'), findsOneWidget);
    expect(find.text('یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».'), findsOneWidget);

    expect(find.text('مسئله و یافتهٔ اصلی'), findsOneWidget);
    expect(find.text('اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.'), findsOneWidget);

    expect(find.text('شواهد و محدودیت پژوهش'), findsOneWidget);
    expect(find.text('منبع یا شاهد چیست؟ چه چیزی هنوز معلوم نیست؟'), findsOneWidget);

    expect(find.text('پژوهش به چه تصمیمی کمک می‌کند؟'), findsOneWidget);

    // ۶. بررسی بخش سطح دیده‌شدن
    expect(find.text('چه کسانی متن کامل را ببینند؟'), findsOneWidget);
    expect(find.text('فقط مسئول بررسی و گروه مربوط'), findsOneWidget);

    // ۷. بررسی بخش پیوست اسناد و مدارک پژوهش
    expect(find.text('پیوست فایل کامل یا مستند پژوهش'), findsOneWidget);
    expect(find.text('انتخاب سند (PDF / Word)'), findsOneWidget);
    expect(find.text('تصویر از گالری'), findsOneWidget);
    expect(find.text('ثبت با دوربین'), findsOneWidget);

    // ۸. بررسی دکمه دستیار هوشمند نمونه
    expect(find.text('مرور این متن با دستیار نمونه'), findsOneWidget);

    // ۹. بررسی دکمه ثبت
    expect(find.text('ثبت و دیدن مسائل مرتبط'), findsOneWidget);

    // ۱۰. پر کردن فرم و ثبت
    final textFields = find.byType(TextFormField);
    expect(textFields, findsNWidgets(4));

    await tester.enterText(textFields.at(0), 'بررسی نشتی آب شبکه آبرسانی');
    await tester.enterText(textFields.at(1), 'هدررفت آب در بخش انشعابات قدیمی');
    await tester.enterText(textFields.at(2), 'داده‌های کنتور هوشمند و اندازه‌گیری فشار');
    await tester.enterText(textFields.at(3), 'اولویت‌بندی نوسازی لوله‌های شبکه');

    // Scroll to submit button and tap
    await tester.ensureVisible(find.text('ثبت و دیدن مسائل مرتبط'));
    await tester.tap(find.text('ثبت و دیدن مسائل مرتبط'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // ثبت در مخزن با موفقیت انجام شد
    expect(mockRepo.records.length, 1);
    expect(mockRepo.records.first.kind, 'research');
    expect(mockRepo.records.first.title, 'بررسی نشتی آب شبکه آبرسانی');
  });

  testWidgets('SharafFormScreen displays pre-attached file when editing record with attachment', (tester) async {
    final mockRepo = MockSharafRepoForForm();
    final editingRec = SharafRecordModel(
      id: 'rec-test-attached',
      userId: 1,
      issueId: 'water',
      kind: 'research',
      title: 'پژوهش ضمیمه‌دار',
      fieldsData: const {
        'summary': 'خلاصه پژوهش پیوست‌دار',
        'attachment_url': 'https://parlinkapp.ir/parlink_backend/uploads/sharaf/test_doc.pdf',
        'attachment_name': 'گزارش_تحلیلی_آب.pdf',
        'attachment_size': 1048576,
      },
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafFormScreen(
            editingRecord: editingRec,
            repository: mockRepo,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('گزارش_تحلیلی_آب.pdf'), findsOneWidget);
    expect(find.text('پیوست شد'), findsOneWidget);
    expect(find.text('1.00 مگابایت'), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
  });

  testWidgets('SharafFormScreen uses generalized student assignment field labels', (tester) async {
    final mockRepo = MockSharafRepoForForm();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => SharafAuthCubit(mockRepo)..checkAuth(),
          child: SharafFormScreen(
            kind: 'assignment',
            issueId: 'water',
            repository: mockRepo,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ارسال فعالیت دانشجویی'), findsWidgets);
    expect(find.text('عنوان فعالیت'), findsOneWidget);
    expect(find.text('یافته و تحقیق شما'), findsOneWidget);
    expect(find.text('پرسش یا نکتهٔ قابل بررسی'), findsOneWidget);
    expect(find.text('شباهت و تفاوت دو رویکرد'), findsNothing);
    expect(find.text('یک پرسش که هنوز نیازمند بررسی است'), findsNothing);
  });
}
