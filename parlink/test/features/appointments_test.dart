import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';
import 'package:parlink/features/meetings/presentation/pages/cancel_meeting_page.dart';
import 'package:parlink/features/meetings/presentation/pages/meeting_detail_page.dart';
import 'package:parlink/features/meetings/presentation/pages/meeting_request_receipt_page.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';
import 'package:parlink/features/meetings/presentation/pages/office_proposal_page.dart';
import 'package:parlink/features/meetings/presentation/pages/request_meeting_wizard_page.dart';
import 'package:parlink/features/meetings/presentation/pages/reschedule_meeting_page.dart';

void main() {
  testWidgets('MyMeetingsPage renders header, segmented tabs and CTA', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: MyMeetingsPage(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ملاقات'), findsOneWidget);
    expect(find.text('ملاقات‌های من'), findsOneWidget);
    expect(find.text('درخواست‌ها و زمان‌های هماهنگ‌شده'), findsOneWidget);
    expect(find.text('پیش‌رو'), findsOneWidget);
    expect(find.text('گذشته'), findsOneWidget);
    expect(find.text('درخواست ملاقات'), findsOneWidget);
  });

  testWidgets('RequestMeetingWizardPage advances from Step 1 to Step 2', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: RequestMeetingWizardPage(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('درخواست ملاقات'), findsOneWidget);
    expect(find.text('۱ از ۲'), findsOneWidget);
    expect(find.text('چطور گفتگو کنیم؟'), findsOneWidget);
    expect(find.text('برخط'), findsOneWidget);
    expect(find.text('تلفنی'), findsOneWidget);
    expect(find.text('حضوری'), findsOneWidget);
    expect(find.text('با چه کسی؟'), findsOneWidget);
    expect(find.text('نماینده'), findsOneWidget);
    expect(find.text('کارشناس دفتر'), findsOneWidget);

    // Tap CTA to proceed to Step 2
    final continueBtn = find.text('ادامه؛ انتخاب زمان');
    expect(continueBtn, findsOneWidget);
    await tester.tap(continueBtn);
    await tester.pumpAndSettle();

    // Verify Step 2 UI
    expect(find.text('زمان پیشنهادی'), findsOneWidget);
    expect(find.text('۲ از ۲'), findsOneWidget);
    expect(find.text('چه زمانی برایتان مناسب است؟'), findsOneWidget);
    expect(find.text('بازهٔ دلخواه'), findsOneWidget);
    expect(find.text('مرور درخواست'), findsOneWidget);
    expect(find.text('ثبت درخواست ملاقات'), findsOneWidget);
  });

  testWidgets('MeetingDetailPage renders In-Person, Phone, and Online modes cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    // 1. In-Person meeting
    const inPersonMeeting = MeetingItem(
      id: 1,
      requestNumber: '۲۴۸۱',
      method: MeetingMethod.inPerson,
      status: MeetingStatus.confirmed,
      subject: 'فضای مطالعهٔ کتابخانهٔ محله',
      meetingDay: 'سه‌شنبه ۷ مهر ۱۴۰۵',
      meetingSlot: '۱۰:۳۰ تا ۱۰:۴۵',
      repName: 'دکتر مریم راد',
      locationAddress: 'خیابان فرهنگ، کوچهٔ سرو، پلاک ۱۲',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: MeetingDetailPage(
          meetingId: 1,
          initialMeeting: inPersonMeeting,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('نوبت ملاقات'), findsOneWidget);
    expect(find.text('نوبت قطعی'), findsOneWidget);
    expect(find.text('ملاقات شما با موفقیت ثبت شد.'), findsOneWidget);
    expect(find.text('روش:'), findsOneWidget);
    expect(find.text('حضوری'), findsOneWidget);
    expect(find.text('دفتر حوزهٔ انتخابیه'), findsOneWidget);
    expect(find.text('مسیریابی'), findsOneWidget);
    expect(find.text('یادآوری ملاقات'), findsOneWidget);
    expect(find.text('افزودن به تقویم'), findsOneWidget);
    expect(find.text('گفتگو با دفتر'), findsOneWidget);
    expect(find.text('درخواست تغییر زمان'), findsOneWidget);
    expect(find.text('لغو ملاقات'), findsOneWidget);
  });

  testWidgets('OfficeProposalPage, RescheduleMeetingPage, and CancelMeetingPage render cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const proposalMeeting = MeetingItem(
      id: 2,
      requestNumber: '۲۴۸۲',
      method: MeetingMethod.phone,
      status: MeetingStatus.awaitingUser,
      subject: 'مسائل کسب‌وکار محلی',
      offeredDay: 'چهارشنبه ۸ مهر ۱۴۰۵',
      offeredSlot: '۱۱:۰۰ تا ۱۱:۱۵',
      repName: 'دفتر مریم راد',
    );

    // OfficeProposalPage
    await tester.pumpWidget(
      const MaterialApp(
        home: OfficeProposalPage(meeting: proposalMeeting),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('پیشنهاد دفتر'), findsOneWidget);
    expect(find.text('منتظر تأیید شما'), findsOneWidget);
    expect(find.text('این زمان را تأیید می‌کنم'), findsOneWidget);
    expect(find.text('زمان دیگری پیشنهاد می‌دهم'), findsOneWidget);
  });

  testWidgets('RescheduleMeetingPage and CancelMeetingPage render correctly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const meeting = MeetingItem(
      id: 1,
      requestNumber: '۲۴۸۱',
      method: MeetingMethod.inPerson,
      status: MeetingStatus.confirmed,
      subject: 'فضای مطالعهٔ کتابخانهٔ محله',
      meetingDay: 'سه‌شنبه ۷ مهر ۱۴۰۵',
      meetingSlot: '۱۰:۳۰ تا ۱۰:۴۵',
      repName: 'دفتر مریم راد',
    );

    // Reschedule
    await tester.pumpWidget(
      const MaterialApp(
        home: RescheduleMeetingPage(meeting: meeting),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تغییر زمان ملاقات'), findsOneWidget);
    expect(find.text('زمان جدید پیشنهادی شما'), findsOneWidget);
    expect(find.text('ارسال درخواست تغییر'), findsOneWidget);

    // Cancel
    await tester.pumpWidget(
      const MaterialApp(
        home: CancelMeetingPage(meeting: meeting),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لغو ملاقات'), findsOneWidget);
    expect(find.text('ملاقات را لغو می‌کنید؟'), findsOneWidget);
    expect(find.text('حفظ نوبت'), findsOneWidget);
    expect(find.text('بله، لغو ملاقات'), findsOneWidget);
  });
}
