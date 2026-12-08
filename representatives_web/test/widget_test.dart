import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/app_shell.dart';
import 'package:parlink_representatives_web/main.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    MockStore.instance.seedDemoForTests();
  });

  testWidgets('splash نشان می‌دهد و به آنبوردینگ می‌رود', (tester) async {
    await tester.pumpWidget(const ParlinkRepresentativesApp());

    // برند روی اسپلش
    expect(find.text('پارلینک نمایندگان'), findsWidgets);

    // عبور از تایمر اسپلش به آنبوردینگ
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('۱ از ۵'), findsOneWidget);
    expect(find.text('ادامه'), findsOneWidget);
  });

  testWidgets('جریان کامل دمو: آنبوردینگ → ورود → خانه', (tester) async {
    await tester.pumpWidget(const ParlinkRepresentativesApp());
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    // حرکت تا آخرین اسلاید
    for (var i = 0; i < 4; i++) {
      expect(find.text('ادامه'), findsOneWidget);
      await tester.tap(find.text('ادامه'));
      await tester.pumpAndSettle();
    }
    expect(find.text('شروع کنید'), findsOneWidget);
    await tester.tap(find.text('شروع کنید'));
    await tester.pumpAndSettle();

    // صفحه ورود نماینده با نام کاربری و رمز عبور
    expect(find.text('ورود'), findsWidgets);
    expect(find.text('نام کاربری'), findsOneWidget);
    expect(find.text('رمز عبور'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    // داشبورد و شل اصلی نماینده
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppShellPage(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('خانه'), findsWidgets);
    expect(find.text('مردم'), findsWidgets);
    expect(find.text('فعالیت‌ها'), findsWidgets);
  });


  test('منطق درون‌حافظه‌ای: پاسخ، اعلان و پیام', () async {
    final store = MockStore.instance;

    // پاسخ به درخواست
    final before = store.pendingResponseCount;
    await store.respondToRequest('REQ-1042', 'پاسخ آزمایشی');
    expect(store.requestById('REQ-1042')!.status, RequestStatus.responded);
    expect(store.pendingResponseCount, before - 1);

    // خواندن اعلان‌ها
    final unreadBefore = store.unreadNotificationCount;
    await store.markAllNotificationsRead();
    expect(store.unreadNotificationCount, 0);
    expect(unreadBefore, greaterThan(0));

    // ارسال پیام در گفتگو (خوانده‌نشده‌های همین گفتگو صفر می‌شود)
    final unreadMessagesBefore = store.unreadMessageCount;
    store.sendMessage('CH-1', 'سلام، پیام آزمایشی');
    final conversation = store.conversationById('CH-1')!;
    expect(conversation.messages.last.text, 'سلام، پیام آزمایشی');
    expect(conversation.messages.last.fromRep, isTrue);
    expect(conversation.unread, 0);
    expect(store.unreadMessageCount, unreadMessagesBefore - 2);

    // ویرایش پروفایل
    store.updateRepresentative(
      store.representative.copyWith(fullName: 'دکتر سارا کریمی'),
    );
    expect(store.representative.fullName, 'دکتر سارا کریمی');
    expect(store.representative.greetingName, 'دکتر کریمی');
  });
}
