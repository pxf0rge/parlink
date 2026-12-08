import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/auth/presentation/pages/login_page.dart';
import 'package:parlink/features/auth/presentation/pages/otp_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Auth Domain & Model Tests', () {
    test('AuthUser serialization and deserialization', () {
      final json = {
        'id': 101,
        'phoneNumber': '09120000000',
        'firstName': 'تستر',
        'lastName': 'پارلینک',
        'fullName': 'تستر پارلینک',
        'role': 'citizen',
        'isOfficial': false,
        'profileCompleted': true,
      };

      final user = AuthUser.fromJson(json);
      expect(user.id, 101);
      expect(user.phoneNumber, '09120000000');
      expect(user.firstName, 'تستر');
      expect(user.lastName, 'پارلینک');
      expect(user.fullName, 'تستر پارلینک');
      expect(user.role, 'citizen');
      expect(user.isOfficial, isFalse);
    });

    test('OtpVerifyResult handles needsRegistration and registered user', () {
      final newResult = OtpVerifyResult(
        needsRegistration: true,
        registrationToken: 'reg_tok_12345',
        phoneNumber: '09120000000',
      );
      expect(newResult.needsRegistration, isTrue);
      expect(newResult.registrationToken, 'reg_tok_12345');
      expect(newResult.user, isNull);

      const existingUser = AuthUser(
        id: 1,
        phoneNumber: '09120000000',
        firstName: 'تستر',
        lastName: 'یک',
        fullName: 'تستر یک',
        profileCompleted: true,
      );
      final verifiedResult = OtpVerifyResult(
        needsRegistration: false,
        user: existingUser,
      );
      expect(verifiedResult.needsRegistration, isFalse);
      expect(verifiedResult.user?.fullName, 'تستر یک');
    });
  });

  group('Auth Widget Tests', () {
    testWidgets('OtpPage renders 5 digit fields, phone number, and submit button', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: OtpPage(phoneNumber: '09120000000'),
        ),
      );

      // Verify 5 text fields for digits exist
      expect(find.byType(TextField), findsNWidgets(5));
      // Verify phone number is shown (digits converted to Persian)
      expect(find.textContaining('۰۹۱۲۰۰۰۰۰۰۰'), findsOneWidget);
      // Verify Submit button exists
      expect(find.text('تأیید و ادامه'), findsOneWidget);
      // Verify Edit Phone button exists
      expect(find.text('ویرایش شماره'), findsOneWidget);
    });

    testWidgets('LoginPage shows validation error below phone box when invalid and submit tapped', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap submit with empty phone
      final submitFinder = find.bySemanticsIdentifier(SemanticsIds.loginSubmit);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      // Verify the red error message is displayed
      const errorMsg = 'شماره تلفن وارد شده معتبر نمی باشد، لطفا با فرمت 09xxxxxxxxx وارد کنید.';
      expect(find.text(errorMsg), findsOneWidget);

      // Verify no SnackBar with "Validation failed" is displayed
      expect(find.text('Validation failed.'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      // Type some characters into the phone field and verify error clears
      final phoneInputFinder = find.bySemanticsIdentifier(SemanticsIds.loginPhoneInput);
      await tester.enterText(phoneInputFinder, '0912');
      await tester.pumpAndSettle();

      // Error should be cleared now
      expect(find.text(errorMsg), findsNothing);
    });

    testWidgets('IranPhoneInputFormatter normalizes Persian digits to English', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      final phoneInputFinder = find.bySemanticsIdentifier(SemanticsIds.loginPhoneInput);
      await tester.enterText(phoneInputFinder, '۰۹۱۲۳۴۵۶۷۸۹');
      await tester.pumpAndSettle();

      expect(find.text('09123456789'), findsOneWidget);
    });
  });
}
