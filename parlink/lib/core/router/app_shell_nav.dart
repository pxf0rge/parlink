import 'package:flutter/foundation.dart';

/// درخواست ناوبری تب شِل شهروند (مثلاً پرش به علاقه‌مندی‌ها پس از سیو یا حساب من).
abstract final class AppShellNav {
  /// ایندکس تب‌ها: 0 حمایتی · 1 نماینده‌ها · 2 خانه · 3 حساب من
  static const int supportTab = 0;
  static const int representativesTab = 1;
  static const int favoritesTab = 1;
  static const int homeTab = 2;
  static const int profileTab = 3;

  static final ValueNotifier<int?> tabRequest = ValueNotifier<int?>(null);
  static final ValueNotifier<int> activeTab = ValueNotifier<int>(homeTab);
  static final ValueNotifier<int> profileRefreshRevision = ValueNotifier<int>(0);

  static void goToFavorites() => tabRequest.value = favoritesTab;
  static void goToHome() => tabRequest.value = homeTab;
  static void goToProfile() => tabRequest.value = profileTab;
  static void notifyProfileUpdated() => profileRefreshRevision.value++;
}
