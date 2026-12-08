import 'package:flutter/material.dart';

/// شناسه پایدار و یکتای عناصر برای ابزارهای تست خودکار (Maestro) و دسترسی‌پذیری (Accessibility).
///
/// الگوی استاندارد: `screen.component.element`
/// مثال: `login.input.phone`, `home.nav.profile`, `profile.button.edit`
abstract final class SemanticsIds {
  // --- اسپلش و آنبوردینگ (Splash & Onboarding) ---
  static const splashLogo = 'splash.image.logo';
  static const splashProgress = 'splash.indicator.loading';
  static const onboardingNext = 'onboarding.button.next';
  static const onboardingSkip = 'onboarding.button.skip';
  static const onboardingStart = 'onboarding.button.start';

  // --- احراز هویت (Auth) ---
  static const loginPhoneInput = 'login.input.phone';
  static const loginSubmit = 'login.button.submit';
  static const loginGoogle = 'login.button.google';
  static const loginSpecialistsNotice = 'login.card.specialists_notice';

  static const otpDigitPrefix = 'otp.input.digit_';
  static String otpDigit(int index) => '$otpDigitPrefix$index';
  static const otpSubmit = 'otp.button.submit';
  static const otpResend = 'otp.button.resend';
  static const otpEditPhone = 'otp.button.edit_phone';

  static const completeProfileFirstName = 'complete_profile.input.first_name';
  static const completeProfileLastName = 'complete_profile.input.last_name';
  static const completeProfileProvince = 'complete_profile.picker.province';
  static const completeProfileCity = 'complete_profile.picker.city';
  static const completeProfileSubmit = 'complete_profile.button.submit';

  // --- ناوبری اصلی (App Shell Bottom Navigation) ---
  static const shellNavSupport = 'shell.nav.support';
  static const shellNavRepresentatives = 'shell.nav.representatives';
  static const shellNavHome = 'shell.nav.home';
  static const shellNavRewards = 'shell.nav.rewards';
  static const shellNavProfile = 'shell.nav.profile';

  // --- صفحه اصلی (Home) ---
  static const homeNotifications = 'home.header.notifications';
  static const homeProfile = 'home.header.profile';
  static const homeScopeMajlis = 'home.scope.majlis';
  static const homeScopeCouncil = 'home.scope.council';
  static const homeStatPoints = 'home.stat.points';
  static const homeStatBadges = 'home.stat.badges';
  static const homeProfileCompletion = 'home.banner.profile_completion';
  static const homeFeaturedSlider = 'home.slider.featured';
  static const homeQuickAccessPrefix = 'home.quick_access.';
  static String homeQuickAccess(String id) => '$homeQuickAccessPrefix$id';
  static const homeKnowBanner = 'home.banner.know';

  // --- پروفایل (Profile) ---
  static const profileAvatar = 'profile.header.avatar';
  static const profileEdit = 'profile.button.edit';
  static const profileMenuInterests = 'profile.menu.interests';
  static const profileMenuBadges = 'profile.menu.badges';
  static const profileMenuActivities = 'profile.menu.activities';
  static const profileMenuSaved = 'profile.menu.saved';
  static const profileMenuMedia = 'profile.menu.media';
  static const profileMenuNotifications = 'profile.menu.notifications';
  static const profileMenuNotificationSettings =
      'profile.menu.notification_settings';
  static const profileMenuLogout = 'profile.menu.logout';
  static const profileMenuDeleteAccount = 'profile.menu.delete_account';
  static const profileLogoutConfirm = 'profile.dialog.logout_confirm';
  static const profileLogoutCancel = 'profile.dialog.logout_cancel';
  static const profileSharafBanner = 'profile.sharaf.banner';
  static const profileSharafPerspectivePrefix = 'profile.sharaf.perspective_';
  static String profileSharafPerspective(String id) =>
      '$profileSharafPerspectivePrefix$id';
  static const profileSharafAddWork = 'profile.sharaf.add_work';
  static const profileSharafAddPost = 'profile.sharaf.add_post';
  static const profileSharafEditProfessional = 'profile.sharaf.edit_professional';
  static const profileSharafPrivacy = 'profile.sharaf.privacy';
  static const profileSharafBadges = 'profile.sharaf.badges';
  static const profileSharafQuests = 'profile.sharaf.quests';
  static const profileSharafJoin = 'profile.sharaf.join';
  static const profileSharafTabWorks = 'profile.sharaf.tab_works';
  static const profileSharafTabPosts = 'profile.sharaf.tab_posts';
  static const profileSharafTabContributions = 'profile.sharaf.tab_contributions';

  // --- شرف (Sharaf) ---
  static const sharafHeaderProfile = 'sharaf.header.profile';

  // --- ویرایش پروفایل (Edit Profile) ---
  static const editProfileAvatar = 'edit_profile.button.avatar';
  static const editProfileFirstName = 'edit_profile.input.first_name';
  static const editProfileLastName = 'edit_profile.input.last_name';
  static const editProfileDisplayName = 'edit_profile.input.display_name';
  static const editProfileEmail = 'edit_profile.input.email';
  static const editProfileGender = 'edit_profile.picker.gender';
  static const editProfileBirthYear = 'edit_profile.picker.birth_year';
  static const editProfileProvince = 'edit_profile.picker.province';
  static const editProfileCity = 'edit_profile.picker.city';
  static const editProfileBio = 'edit_profile.input.bio';
  static const editProfileSave = 'edit_profile.button.save';

  // --- پیشنهادات (Suggestions) ---
  static const suggestionCreateTitle = 'suggestion_create.input.title';
  static const suggestionCreateProblem = 'suggestion_create.input.problem';
  static const suggestionCreateSolution = 'suggestion_create.input.solution';
  static const suggestionCreateNext = 'suggestion_create.button.next';
  static const suggestionCreateBack = 'suggestion_create.button.back';
  static const suggestionCreateSubmit = 'suggestion_create.button.submit';
  static const suggestionReceiptCopy = 'suggestion_receipt.button.copy';
  static const suggestionReceiptHome = 'suggestion_receipt.button.home';

  // --- نمایندگان (Representatives) ---
  static const repScopeParliament = 'representatives.scope.parliament';
  static const repScopeCouncil = 'representatives.scope.council';
  static const repSearchInput = 'representatives.input.search';
  static const repSearchClear = 'representatives.button.clear_search';
  static const repFilterButton = 'representatives.button.filter';
  static const repFilterProvince = 'representatives.filter.province';
  static const repFilterCommission = 'representatives.filter.commission';
  static const repCardPrefix = 'representatives.card.';
  static String repCard(String id) => '$repCardPrefix$id';

  // --- پیگیری‌ها (Tracking) ---
  static const trackingTabSuggestions = 'tracking.tab.suggestions';
  static const trackingTabMeetings = 'tracking.tab.meetings';
  static const trackingTabRequests = 'tracking.tab.requests';

  // --- قوانین (Laws) ---
  static const lawsSearchInput = 'laws.input.search';
  static const lawsAiAskInput = 'laws_ai.input.query';
  static const lawsAiAskSubmit = 'laws_ai.button.submit';

  // --- بازی قانون (Law Game) ---
  static const lawGameStart = 'law_game.button.start';
  static const lawGameAnswerPrefix = 'law_game.button.answer_';
  static String lawGameAnswer(String id) => '$lawGameAnswerPrefix$id';

  // --- شرف (Sharaf) ---
  static const sharafHeaderBack = 'sharaf.header.back';
  static const sharafStudentTaskCardPrefix = 'sharaf.student.task_';
  static String sharafStudentTaskCard(int id) =>
      '$sharafStudentTaskCardPrefix$id';
  static const sharafStudentTaskAction = 'sharaf.student.button.action';
  static const sharafStudentTaskRefresh = 'sharaf.student.button.refresh';
  static const sharafStudentTaskSubmissionPrefix = 'sharaf.student.submission_';
  static String sharafStudentTaskSubmission(String id) =>
      '$sharafStudentTaskSubmissionPrefix$id';
}

/// ویجت پوشش‌دهنده Semantics استاندارد پارلینک
///
/// این ویجت ویژگی `identifier` را روی Semantic Tree تنظیم می‌کند تا
/// به صورت مستقیم به `AccessibilityNodeInfo.setViewIdResourceName` در اندروید
/// نگاشت شود و توسط ابزار تست خودکار Maestro قابل شناسایی باشد.
class AppSemantics extends StatelessWidget {
  const AppSemantics({
    super.key,
    required this.identifier,
    this.label,
    this.hint,
    this.button,
    this.enabled,
    this.selected,
    this.checked,
    this.textField,
    this.tooltip,
    this.excludeSemantics = false,
    required this.child,
  });

  /// شناسه یکتا و پایدار (الگوی `screen.component.element`)
  final String identifier;

  /// عنوان قابل خواندن توسط صفحه‌خوان‌های صوتی (TalkBack / VoiceOver)
  final String? label;

  /// راهنمای اضافی برای صفحه‌خوان
  final String? hint;

  /// آیا عنصر یک دکمه تعاملی است؟
  final bool? button;

  /// آیا عنصر فعال و قابل کلیک است؟
  final bool? enabled;

  /// آیا عنصر انتخاب شده است؟ (مانند تب‌ها و چیپ‌ها)
  final bool? selected;

  /// وضعیت تیک خوردن (برای Checkbox و Switch)
  final bool? checked;

  /// آیا عنصر یک فیلد متنی است؟
  final bool? textField;

  /// متن راهنما (Tooltip)
  final String? tooltip;

  /// در صورت نیاز به حذف از Semantic Tree
  final bool excludeSemantics;

  /// ویجت فرزند
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (excludeSemantics) {
      return ExcludeSemantics(child: child);
    }
    return Semantics(
      identifier: identifier,
      label: label,
      hint: hint,
      button: button,
      enabled: enabled,
      selected: selected,
      checked: checked,
      textField: textField,
      tooltip: tooltip,
      child: child,
    );
  }
}

/// افزونه‌ی ساده برای اضافه کردن Semantics بدون تو در تو کردن عمیق کد
extension AppSemanticsExtension on Widget {
  Widget withSemantics({
    required String identifier,
    String? label,
    String? hint,
    bool? button,
    bool? enabled,
    bool? selected,
    bool? checked,
    bool? textField,
    String? tooltip,
  }) {
    return Semantics(
      identifier: identifier,
      label: label,
      hint: hint,
      button: button,
      enabled: enabled,
      selected: selected,
      checked: checked,
      textField: textField,
      tooltip: tooltip,
      child: this,
    );
  }
}
