/// نقش نشست در اپ نمایندگان — نماینده یا مسئول دفتر.
enum SessionRole {
  representative,
  officeChief,
  councilMember;

  String get label => switch (this) {
        SessionRole.representative => 'نماینده مجلس',
        SessionRole.officeChief => 'مسئول دفتر',
        SessionRole.councilMember => 'عضو شورای اسلامی شهر',
      };

  static SessionRole? fromApi(String? raw) => switch (raw) {
        'representative' => SessionRole.representative,
        'office_chief' => SessionRole.officeChief,
        'council_member' => SessionRole.councilMember,
        _ => null,
      };

  String get apiKey => switch (this) {
        SessionRole.representative => 'representative',
        SessionRole.officeChief => 'office_chief',
        SessionRole.councilMember => 'council_member',
      };
}

/// کلید میانبرهای داشبورد — برای کنترل دسترسی مسئول دفتر و عضو شورا.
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
  static const settings = 'settings';

  /// مسئول دفتر کارهای عملیاتی دفتر را دارد؛ صفحه عمومی مطالب برایش باز است.
  /// بخش‌های شخصی/هم‌ترازی نماینده‌ها بسته می‌ماند.
  static const officeChiefBlocked = <String>{
    repSpace,
    myField,
    experienceTransfer,
  };

  /// عضو شورا دسترسی‌های محلی و شهری دارد؛ امکانات مختص نمایندگان مجلس (مانند مسکن/خدمات رفاهی مجلس) مسدود است.
  static const councilMemberBlocked = <String>{
    housing,
  };

  static bool isAllowed(SessionRole role, String featureKey) {
    if (role == SessionRole.representative) return true;
    if (role == SessionRole.councilMember) {
      return !councilMemberBlocked.contains(featureKey);
    }
    return !officeChiefBlocked.contains(featureKey);
  }
}
