import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/people_network/presentation/pages/conversation_to_suggestion_page.dart';
import 'package:parlink/features/people_network/presentation/pages/my_activity_page.dart';
import 'package:parlink/features/people_network/presentation/pages/people_dialogue_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_detail_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_review_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_status_page.dart';
import 'package:parlink/features/people_network/presentation/pages/write_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/district_topic_filter_sheet.dart';

void main() {
  testWidgets('PeopleDialoguePage renders hero banner, filter pill, tabs, and post cards', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: PeopleDialoguePage(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('گفتگوی مردم'), findsAtLeastNWidgets(1));
    expect(find.text('حوزهٔ نمونه'), findsOneWidget);
    expect(find.text('همهٔ موضوع‌ها'), findsOneWidget);
    expect(find.text('همه'), findsOneWidget);
    expect(find.text('دنبال‌شده‌ها'), findsOneWidget);
    expect(find.text('فعالیت من'), findsOneWidget);
    expect(find.text('نوشتن پست'), findsOneWidget);
  });

  testWidgets('DistrictTopicFilterSheet renders topic grid, province, district, and submit button', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DistrictTopicFilterSheet(),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('کدام گفتگوها را ببینید؟'), findsOneWidget);
    expect(find.text('حوزه و موضوع دلخواه‌تان را انتخاب کنید.'), findsOneWidget);
    expect(find.text('تهران'), findsOneWidget);
    expect(find.text('حوزهٔ نمونه'), findsOneWidget);
    expect(find.text('پیدا کردن حوزه با موقعیت من'), findsOneWidget);
    expect(find.text('آموزش و مهارت'), findsOneWidget);
    expect(find.text('فرهنگ و کتاب'), findsOneWidget);
    expect(find.text('دنبال کردن این موضوع'), findsOneWidget);
    expect(find.text('نمایش گفتگوها'), findsOneWidget);
  });

  testWidgets('WritePostPage renders composer and actions', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: WritePostPage(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('نوشتن پست'), findsOneWidget);
    expect(find.text('بازبینی و انتشار'), findsOneWidget);
    expect(find.text('پیش‌نویس'), findsOneWidget);
  });

  testWidgets('PostReviewPage renders review view', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: PostReviewPage(postId: 1),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('بازبینی پست'), findsAtLeastNWidgets(1));
    expect(find.text('یک نگاه آخر'), findsOneWidget);
    expect(find.text('قبل از انتشار، موضوع و متن را بررسی کنید.'), findsOneWidget);
  });

  testWidgets('MyActivityPage renders tabs and filter chips cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: MyActivityPage(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('فعالیت من'), findsAtLeastNWidgets(1));
    expect(find.text('پست‌ها'), findsOneWidget);
    expect(find.text('پاسخ‌ها'), findsOneWidget);
    expect(find.text('ذخیره‌ها'), findsOneWidget);
    expect(find.text('همه'), findsOneWidget);
    expect(find.text('پیش‌نویس'), findsOneWidget);
    expect(find.text('نیاز به توجه'), findsOneWidget);
  });

  testWidgets('PostStatusPage renders cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: PostStatusPage(postId: 1),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('وضعیت پست'), findsOneWidget);
  });

  testWidgets('PostDetailPage and ConversationToSuggestionPage render cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: PostDetailPage(postId: 1),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('گفتگو'), findsOneWidget);
    expect(find.text('تبدیل به پیشنهاد'), findsOneWidget);

    // ConversationToSuggestionPage
    await tester.pumpWidget(
      const MaterialApp(
        home: ConversationToSuggestionPage(
          postId: 1,
          initialTitle: 'کلاس عصر؛ چه مهارتی یاد بگیریم؟',
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('از گفتگو به پیشنهاد'), findsOneWidget);
    expect(find.text('جمع‌بندی گفتگو'), findsOneWidget);
    expect(find.text('ساخت پیشنهاد از گفتگو'), findsOneWidget);
  });
}
