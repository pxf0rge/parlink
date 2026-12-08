/// نقش نشست در اپ نمایندگان — نماینده یا مسئول دفتر.
enum SessionRole {
  representative,
  officeChief;

  String get label => switch (this) {
        SessionRole.representative => 'نماینده',
        SessionRole.officeChief => 'مسئول دفتر',
      };

  static SessionRole? fromApi(String? raw) => switch (raw) {
        'representative' => SessionRole.representative,
        'office_chief' => SessionRole.officeChief,
        _ => null,
      };

  String get apiKey => switch (this) {
        SessionRole.representative => 'representative',
        SessionRole.officeChief => 'office_chief',
      };
}

/// کلید میانبرهای داشبورد — برای کنترل دسترسی مسئول دفتر.
abstract final class DashboardFeature {
  static const peopleHub = 'peopleHub';
  static const requests = 'requests';
  static const messages = 'messages';
  static const newActivity = 'newActivity';
  static const repSpace = 'repSpace';
  static const lawExplorer = 'lawExplorer';
  static const myField = 'myField';
  static const publicPage = 'publicPage';
  static const supportDesk = 'supportDesk';
  static const housing = 'housing';
  static const mediaRequests = 'mediaRequests';
  static const officeTraining = 'officeTraining';
  static const experienceTransfer = 'experienceTransfer';
  static const executiveAgencies = 'executiveAgencies';
  static const virtualSession = 'virtualSession';
  static const repMeetings = 'repMeetings';
  static const repVotes = 'repVotes';
  static const settings = 'settings';

  /// مسئول دفتر کارهای عملیاتی دفتر را دارد؛ صفحه عمومی مطالب برایش باز است.
  /// بخش‌های شخصی/هم‌ترازی نماینده‌ها بسته می‌ماند.
  static const officeChiefBlocked = <String>{
    repSpace,
    myField,
    experienceTransfer,
  };

  static bool isAllowed(SessionRole role, String featureKey) {
    if (role == SessionRole.representative) return true;
    return !officeChiefBlocked.contains(featureKey);
  }
}
