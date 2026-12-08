import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/community/presentation/pages/community_suggestions_page.dart';
import 'package:parlink/features/community/presentation/pages/proposal_discussion_page.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_timeline_page.dart';

void main() {
  testWidgets('CommunitySuggestionsPage renders 3 tabs, banner, and cards', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: CommunitySuggestionsPage(),
      ),
    );

    await tester.pump();

    // Verify 3 tabs
    expect(find.text('همه'), findsOneWidget);
    expect(find.text('پیشنهادهای من'), findsOneWidget);
    expect(find.text('حمایت‌های من'), findsOneWidget);
    expect(find.text('+ ثبت پیشنهاد تازه'), findsOneWidget);

    // Switch to "پیشنهادهای من"
    await tester.tap(find.text('پیشنهادهای من'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify banner
    expect(find.text('ایده‌های شما، یک‌جا'), findsOneWidget);
  });

  testWidgets('ProposalDiscussionPage and SuggestionTimelinePage render cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProposalDiscussionPage(
          proposalTitle: 'افزایش ساعت کار کتابخانه‌ها',
        ),
      ),
    );

    await tester.pump();

    expect(find.text('گفتگوی پیشنهاد'), findsOneWidget);
    expect(find.text('افزایش ساعت کار کتابخانه‌ها'), findsOneWidget);

    // Timeline page test with real suggestion model
    final testSuggestion = Suggestion(
      id: '3187',
      authorId: '1',
      authorName: 'شهروند نمونه',
      authorAvatar: null,
      suggestionType: SuggestionType.publicServiceImprovement,
      locationScope: LocationScope.city,
      location: const SuggestionLocation(cityName: 'تهران'),
      title: 'کلاس‌های مهارت در ساعت عصر',
      description: 'توضیحات آزمایشی پیشنهاد',
      publishToPeopleNetwork: true,
      createdAt: DateTime(2026, 10, 1),
      status: SuggestionStatus.underReview,
      supportCount: 12,
      notUsefulCount: 0,
      relatedDomains: const ['آموزش'],
      targetOfficeName: 'دفتر نماینده منتخب',
      timeline: const [
        SuggestionTimelineStep(
          status: 'submitted',
          title: 'پیشنهاد ثبت شد',
          description: 'پیشنهاد با موفقیت در سیستم ثبت گردید.',
          date: '۱۴۰۵/۰۷/۰۱',
          isDone: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SuggestionTimelinePage(
          suggestion: testSuggestion,
        ),
      ),
    );

    await tester.pump();

    expect(find.text('مسیر بررسی'), findsOneWidget);
    expect(find.text('کلاس‌های مهارت در ساعت عصر'), findsOneWidget);
    expect(find.text('وضعیت انتشار'), findsOneWidget);
    expect(find.text('وضعیت رسیدگی'), findsOneWidget);
    expect(find.text('پیشنهاد ثبت شد'), findsOneWidget);
    expect(find.text('بازگشت'), findsOneWidget);
  });
}
