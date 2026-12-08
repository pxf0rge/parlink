/// Asset + font references for the Parlink Representatives app.
abstract final class AppAssets {
  /// Primary brand mark (transparent background) — used across the UI.
  static const String icon = 'assets/icon_transparent.png';

  /// Transparent brand mark.
  static const String iconTransparent = 'assets/icon_transparent.png';

  /// Solid brand mark with background (retained for launcher generation).
  static const String iconWithBackground = 'assets/icon.png';

  /// Majlis photograph used in parliamentary sections / activity details.
  static const String majlisPhoto = 'assets/majlis_photo.png';

  static const String fontVazirmatn = 'Vazirmatn';

  // Feature glyphs (shared with Citizen app)
  static const String iconMeeting = 'assets/icons/meeting.png';
  static const String iconChat = 'assets/icons/chat.png';
  static const String iconPeople = 'assets/icons/people.png';
  static const String iconPoll = 'assets/icons/poll.png';
  static const String iconNetwork = 'assets/icons/network.png';
  static const String iconSuggestions = 'assets/icons/suggestions.png';
  static const String iconMedia = 'assets/icons/media.png';
  static const String iconSupport = 'assets/icons/support.png';
  static const String iconVideo = 'assets/icons/video.png';
  static const String iconHome = 'assets/icons/home.png';
  static const String iconParticipate = 'assets/icons/participate.png';
  static const String iconFollowUp = 'assets/icons/follow_up.png';
  static const String iconAccount = 'assets/icons/account.png';
  static const String iconBook = 'assets/icons/book.png';
  static const String iconAward = 'assets/icons/award.png';
  static const String iconNotification = 'assets/icons/notification.png';
  static const String iconSettings = 'assets/icons/settings.png';
  static const String iconLocation = 'assets/icons/location.png';
  static const String iconEdit = 'assets/icons/edit.png';
  static const String iconLawsAi = 'assets/icons/laws_ai.png';
  static const String iconShield = 'assets/icons/shield.png';
  static const String iconMyRep = 'assets/icons/my_rep.png';
  static const String iconCreateSuggestion = 'assets/icons/create_suggestion.png';
  static const String iconLawGame = 'assets/icons/law_game.png';
  static const String iconOtp = 'assets/icons/otp_code.png';
  static const String iconHousing = 'assets/icons/housing.png';
  static const String iconOfficeTraining = 'assets/icons/office_training.png';
  static const String iconExperienceTransfer = 'assets/icons/experience_transfer.png';

  // Onboarding illustrations
  static const String onboardingStep1 = 'assets/onboarding/step1.png';
  static const String onboardingStep2 = 'assets/onboarding/step2.png';
  static const String onboardingStep3 = 'assets/onboarding/step3.png';
  static const String onboardingStep4 = 'assets/onboarding/step4.png';
  static const String onboardingStep5 = 'assets/onboarding/step5.png';

  /// Always returns transparent icon without background for in-app UI.
  static String brandIcon({bool onLightBackground = true}) => iconTransparent;
}
