import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/core/router/app_mode_controller.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/profile/domain/models/user_profile.dart';
import 'package:parlink_representatives/domain/session_role.dart' as rep_role;
import 'package:parlink_representatives/domain/store/mock_store.dart' as rep_store;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Unified Parlink App Integration Tests', () {
    test('1. AppModeController toggles and switches modes cleanly', () async {
      final controller = AppModeController.instance;
      await controller.initialize(defaultMode: AppViewMode.citizen);

      expect(controller.isCitizen, isTrue);
      expect(controller.isRepresentative, isFalse);

      await controller.switchToRepresentative();
      expect(controller.isRepresentative, isTrue);
      expect(controller.isCitizen, isFalse);

      await controller.switchToCitizen();
      expect(controller.isCitizen, isTrue);
      expect(controller.isRepresentative, isFalse);

      controller.toggleMode();
      expect(controller.isRepresentative, isTrue);
    });

    test('2. Role-based access control enforces login-based representative session', () async {
      final store = rep_store.MockStore.instance;
      store.signOut();
      expect(store.sessionPhone, isEmpty);

      // Dedicated representative login signs into store
      store.signIn(
        role: rep_role.SessionRole.representative,
        phone: '09121112233',
        fullName: 'دکتر محمد صادقی',
      );
      expect(store.sessionPhone.isNotEmpty, isTrue);
      expect(store.isRepresentative, isTrue);

      // Sign out completely clears representative panel access
      store.signOut();
      expect(store.sessionPhone, isEmpty);
    });

    test('3. AuthUser & UserProfile correctly identify official roles and districts', () {
      final repAuth = AuthUser.fromJson({
        'id': 101,
        'firstName': 'محمد',
        'lastName': 'صادقی',
        'fullName': 'دکتر محمد صادقی',
        'phoneNumber': '09121112233',
        'role': 'representative',
        'electoralDistrict': 'تهران',
        'representationPeriod': 'دوره ۱۲',
        'profileCompleted': true,
      });

      expect(repAuth.isRepresentative, isTrue);
      expect(repAuth.isOfficeChief, isFalse);
      expect(repAuth.isCouncilMember, isFalse);
      expect(repAuth.isOfficial, isTrue);
      expect(repAuth.electoralDistrict, equals('تهران'));

      final councilProfile = UserProfile.fromJson({
        'id': 102,
        'firstName': 'علی',
        'lastName': 'اکبری',
        'fullName': 'علی اکبری',
        'role': 'council_member',
        'cityName': 'مشهد',
        'councilRole': 'رئیس شورا',
        'profileCompleted': true,
      });

      expect(councilProfile.isCouncilMember, isTrue);
      expect(councilProfile.isRepresentative, isFalse);
      expect(councilProfile.isOfficial, isTrue);

      final citizenProfile = UserProfile.fromJson({
        'id': 103,
        'firstName': 'سارا',
        'lastName': 'رضایی',
        'fullName': 'سارا رضایی',
        'role': 'citizen',
        'profileCompleted': true,
      });

      expect(citizenProfile.isRepresentative, isFalse);
      expect(citizenProfile.isOfficial, isFalse);
    });

    test('4. Representative MockStore signIn integrates with official Auth payload', () {
      final store = rep_store.MockStore.instance;
      store.ensureSeeded();

      store.signIn(
        role: rep_role.SessionRole.representative,
        phone: '09121112233',
        fullName: 'دکتر محمد صادقی',
        electoralDistrict: 'تهران و شمیرانات',
        representationPeriod: 'دوره دوازدهم',
        province: 'تهران',
        cityName: 'تهران',
      );

      expect(store.isRepresentative, isTrue);
      expect(store.sessionPhone, equals('09121112233'));
      expect(store.representative.fullName, equals('دکتر محمد صادقی'));
      expect(store.representative.district, equals('تهران و شمیرانات'));
      expect(store.representative.period, equals('دوره دوازدهم'));

      store.signOut();
      expect(store.sessionPhone, isEmpty);
    });
  });
}
