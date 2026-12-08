import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/features/auth/presentation/pages/login_page.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/home/presentation/widgets/home_sections.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';

void main() {
  group('Accessibility & Semantics Tree Verification Tests', () {
    testWidgets('AppSemantics and extension assign correct properties in SemanticsTree', (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Text('Static element').withSemantics(
                  identifier: 'test.widget.custom',
                  label: 'برچسب دسترسی سفارشی',
                  button: true,
                  selected: true,
                ),
                AppSemantics(
                  identifier: 'test.input.custom',
                  label: 'ورودی تست',
                  textField: true,
                  child: const TextField(),
                ),
              ],
            ),
          ),
        ),
      );

      final customBtnNode = tester.getSemantics(find.bySemanticsIdentifier('test.widget.custom'));
      expect(customBtnNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(customBtnNode.hasFlag(SemanticsFlag.isSelected), isTrue);
      expect(customBtnNode.label, contains('برچسب دسترسی سفارشی'));

      final inputNode = tester.getSemantics(find.bySemanticsIdentifier('test.input.custom'));
      expect(inputNode.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(inputNode.label, 'ورودی تست');

      semanticsHandle.dispose();
    });

    testWidgets('AuthPrimaryButton and AuthOutlineButton have valid button semantics and identifiers', (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AuthPrimaryButton(
                  label: 'ورود به سامانه',
                  onPressed: () {},
                  semanticsIdentifier: SemanticsIds.loginSubmit,
                ),
                AuthOutlineButton(
                  label: 'ورود با گوگل',
                  onPressed: () {},
                  semanticsIdentifier: SemanticsIds.loginGoogle,
                ),
              ],
            ),
          ),
        ),
      );

      final submitNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.loginSubmit));
      expect(submitNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(submitNode.hasFlag(SemanticsFlag.isEnabled), isTrue);
      expect(submitNode.label, 'ورود به سامانه');

      final googleNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.loginGoogle));
      expect(googleNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(googleNode.hasFlag(SemanticsFlag.isEnabled), isTrue);
      expect(googleNode.label, 'ورود با گوگل');

      semanticsHandle.dispose();
    });

    testWidgets('LoginPage renders stable Semantics identifiers for Maestro automation', (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Find Phone TextField by stable Semantics Identifier
      final phoneNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.loginPhoneInput));
      expect(phoneNode.hasFlag(SemanticsFlag.isTextField), isTrue);

      // Find Submit button by stable Semantics Identifier
      final submitNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.loginSubmit));
      expect(submitNode.hasFlag(SemanticsFlag.isButton), isTrue);

      // Find Google button by stable Semantics Identifier
      final googleNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.loginGoogle));
      expect(googleNode.hasFlag(SemanticsFlag.isButton), isTrue);

      // Find specialist notice by stable Semantics Identifier
      expect(find.bySemanticsIdentifier(SemanticsIds.loginSpecialistsNotice), findsOneWidget);

      semanticsHandle.dispose();
    });

    testWidgets('ParlinkBottomNavigation provides distinct IDs and button/selected semantics', (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: ParlinkBottomNavigation(
              currentIndex: 2, // Home is selected
              onTap: (_) {},
            ),
          ),
        ),
      );

      final homeNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.shellNavHome));
      expect(homeNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(homeNode.hasFlag(SemanticsFlag.isSelected), isTrue);

      final supportNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.shellNavSupport));
      expect(supportNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(supportNode.hasFlag(SemanticsFlag.isSelected), isFalse);

      final repNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.shellNavRepresentatives));
      expect(repNode.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(repNode.hasFlag(SemanticsFlag.isSelected), isFalse);

      semanticsHandle.dispose();
    });

    testWidgets('CreateSuggestionPage Step 2 exposes form field Semantics identifiers', (tester) async {
      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        const MaterialApp(
          home: CreateSuggestionPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Advance from Step 1 to Step 2
      await tester.tap(find.text('ادامه؛ نوشتن ایده'));
      await tester.pumpAndSettle();

      // Verify the 3 text fields are reachable via their stable semantics identifiers
      expect(find.bySemanticsIdentifier(SemanticsIds.suggestionCreateTitle), findsOneWidget);
      expect(find.bySemanticsIdentifier(SemanticsIds.suggestionCreateProblem), findsOneWidget);
      expect(find.bySemanticsIdentifier(SemanticsIds.suggestionCreateSolution), findsOneWidget);

      final titleNode = tester.getSemantics(find.bySemanticsIdentifier(SemanticsIds.suggestionCreateTitle));
      expect(titleNode.hasFlag(SemanticsFlag.isTextField), isTrue);

      semanticsHandle.dispose();
    });
  });
}
