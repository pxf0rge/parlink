import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';

void main() {
  testWidgets('VerifiedSeal renders without throwing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: VerifiedSeal(size: 24),
          ),
        ),
      ),
    );

    expect(find.byType(VerifiedSeal), findsOneWidget);
  });

  testWidgets('RepresentativesPage renders dual switcher and domain tabs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RepresentativesPage(),
      ),
    );

    // Initial pump and wait for bootstrap timers/requests to finish
    await tester.pump(const Duration(seconds: 15));

    // Verify dual switcher texts
    expect(find.text('مجلس شورای اسلامی'), findsOneWidget);
    expect(find.text('شورای اسلامی شهر'), findsOneWidget);

    // Verify domain tabs for Parliament
    expect(find.text('حوزۀ من'), findsOneWidget);
    expect(find.text('همۀ حوزه‌ها'), findsOneWidget);
    expect(find.text('دنبال‌شده‌ها'), findsOneWidget);

    // Switch to Council
    await tester.tap(find.text('شورای اسلامی شهر'));
    await tester.pump(const Duration(seconds: 15));

    // Verify Council domain tabs
    expect(find.text('شهر من'), findsOneWidget);
    expect(find.text('همۀ شهرها'), findsOneWidget);
    expect(find.text('دنبال‌شده‌ها'), findsOneWidget);
  });
}
