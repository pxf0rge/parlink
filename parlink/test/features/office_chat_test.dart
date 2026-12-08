import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/representatives/presentation/pages/office_attachment_preview_page.dart';
import 'package:parlink/features/representatives/presentation/pages/office_conversations_inbox_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_office_chat_page.dart';
import 'package:parlink/features/representatives/presentation/pages/review_request_draft_page.dart';

void main() {
  testWidgets('OfficeConversationsInboxPage renders tabs and conversation cards', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: OfficeConversationsInboxPage(),
      ),
    );

    await tester.pump();

    expect(find.text('گفتگو با دفتر'), findsOneWidget);
    expect(find.text('دفتر مریم راد'), findsOneWidget);
    expect(find.text('دفتر منتخب شما'), findsOneWidget);
    expect(find.text('خوانده‌نشده'), findsOneWidget);
    expect(find.text('بایگانی'), findsOneWidget);
    expect(find.text('گفتگوی جدید'), findsOneWidget);
  });

  testWidgets('RepresentativeOfficeChatPage renders staff bubble and action review card', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: RepresentativeOfficeChatPage(
          representativeName: 'مریم راد',
          representativeId: 101,
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify office header and messages
    expect(find.text('دفتر مریم راد'), findsOneWidget);
    expect(find.text('نرگس احمدی • کارشناس دفتر'), findsNWidgets(2));
    expect(find.text('توضیح کتابخانه.pdf'), findsOneWidget);
    expect(find.text('پیگیری این موضوع'), findsOneWidget);
    expect(find.text('مرور درخواست'), findsOneWidget);
  });

  testWidgets('OfficeAttachmentPreviewPage renders cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: OfficeAttachmentPreviewPage(
          fileName: 'توضیح کتابخانه.pdf',
        ),
      ),
    );

    await tester.pump();

    expect(find.text('ارسال به دفتر'), findsOneWidget);
    expect(find.text('توضیح دربارهٔ کتابخانه'), findsOneWidget);
    expect(find.text('موضوع: کمبود فضای مطالعه'), findsOneWidget);
  });

  testWidgets('ReviewRequestDraftPage renders cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: ReviewRequestDraftPage(),
      ),
    );

    await tester.pump();

    expect(find.text('مرور درخواست'), findsOneWidget);
    expect(find.text('پیش‌نویس'), findsOneWidget);
    expect(find.text('این موضوع را پیگیری کنیم؟'), findsOneWidget);
    expect(find.text('کمبود فضای مطالعهٔ کتابخانه'), findsOneWidget);
    expect(find.text('ادامهٔ ثبت درخواست'), findsOneWidget);
  });
}
