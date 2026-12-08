// Smoke test for the web app: the app shell builds and shows the login screen
// when there is no saved session.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parlink_web/main.dart';

void main() {
  testWidgets('App builds and shows login screen without a session',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ParlinkWebApp());
    // Splash spinner animates indefinitely, so use fixed pumps instead of
    // pumpAndSettle: let the session check finish and the route push settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('با شماره موبایل وارد شوید'), findsOneWidget);
  });
}