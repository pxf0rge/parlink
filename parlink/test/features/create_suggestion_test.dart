import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_receipt_page.dart';

void main() {
  testWidgets('CreateSuggestionPage advances through 3 steps and validates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CreateSuggestionPage(),
      ),
    );

    await tester.pump();

    // Verify Step 1
    expect(find.text('۱ از ۳'), findsOneWidget);
    expect(find.text('پیشنهاد شما دربارهٔ چیست؟'), findsOneWidget);
    expect(find.text('بهبود خدمات عمومی'), findsOneWidget);
    expect(find.text('ادامه؛ نوشتن ایده'), findsOneWidget);

    // Click next to Step 2
    await tester.tap(find.text('ادامه؛ نوشتن ایده'));
    await tester.pumpAndSettle();

    // Verify Step 2
    expect(find.text('۲ از ۳'), findsOneWidget);
    expect(find.text('ایده‌تان را ساده بنویسید'), findsOneWidget);
    expect(find.text('عنوان پیشنهاد'), findsOneWidget);
    expect(find.text('چه مشکلی وجود دارد؟'), findsOneWidget);
    expect(find.text('راه پیشنهادی شما چیست؟'), findsOneWidget);

    // Attempting to proceed without input shows warning
    await tester.tap(find.text('ادامه؛ مقصد و انتشار'));
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);

    // Fill form
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'کلاس‌های مهارت در ساعت عصر');
    await tester.enterText(textFields.at(1), 'کلاس‌ها فقط صبح برگزار می‌شوند.');
    await tester.enterText(textFields.at(2), 'برگزاری در ساعت عصر.');
    await tester.pump();

    // Proceed to Step 3
    await tester.tap(find.text('ادامه؛ مقصد و انتشار'));
    await tester.pumpAndSettle();

    // Verify Step 3
    expect(find.text('۳ از ۳'), findsOneWidget);
    expect(find.text('کلاس‌های مهارت در ساعت عصر'), findsOneWidget);
    expect(find.text('برای بررسی به'), findsOneWidget);
    expect(find.text('چه کسانی ببینند؟'), findsOneWidget);
    expect(find.text('تأیید و ارسال پیشنهاد'), findsOneWidget);
  });

  testWidgets('SuggestionReceiptPage displays dual status badges and copy button', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SuggestionReceiptPage(
          suggestionCode: '3187',
          title: 'کلاس‌های مهارت در ساعت عصر',
        ),
      ),
    );

    await tester.pump();

    expect(find.text('ایده‌تان به دست ما رسید'), findsOneWidget);
    expect(find.text('کلاس‌های مهارت در ساعت عصر'), findsOneWidget);
    expect(find.text('انتشار عمومی'), findsOneWidget);
    expect(find.text('بررسی دفتر'), findsOneWidget);
    expect(find.text('پیگیری پیشنهاد'), findsOneWidget);
    expect(find.text('کپی'), findsOneWidget);

    // Tap copy
    await tester.tap(find.text('کپی'));
    await tester.pump();
    expect(find.text('کد پیشنهاد در حافظه کپی شد'), findsOneWidget);
  });
}
