abstract final class AppAssets {
  /// Primary brand mark (transparent background) — used across the UI.
  static const String icon = 'assets/icon_transparent.png';

  /// Transparent brand mark.
  static const String iconTransparent = 'assets/icon_transparent.png';

  /// Solid brand mark with background (retained for launcher generation).
  static const String iconWithBackground = 'assets/icon.png';

  static const String majlisHero = 'assets/majlis/majlis.png';
  static const String knowMajlis = 'assets/home/know_majlis.png';
  static const String knowCouncil = 'assets/home/know_council.png';
  static const String sliderLawGame = 'assets/home/slider_law_game.png';
  static const String sliderLaws = 'assets/home/slider_laws.png';
  static const String sliderParliament = 'assets/home/slider_parliament.png';
  static const String fontVazirmatn = 'Vazirmatn';
  static const String onboardingJson = 'assets/onboarding/parlink_onboarding.json';

  // Feature glyphs (transparent PNG, no plate background)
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

  // 3D & Reconstructed Brand / UI Assets
  static const String parlinkLogo3d = 'assets/images/branding/parlink_logo_3d.webp';
  static const String profileAvatar3d = 'assets/images/user/profile_avatar_hijab_3d.webp';
  static const String groupBadge3d = 'assets/images/illustrations/group_badge_3d.webp';
  static const String emptySearchMagnifier3d = 'assets/images/illustrations/empty_search_magnifier_3d.webp';
  static const String avatarSphereMint = 'assets/images/components/avatar_sphere_mint.webp';
  static const String verifiedSeal = 'assets/icons/ic_verified_seal.png';

  /// Always returns transparent icon without background for in-app UI.
  static String brandIcon({bool onLightBackground = true}) => iconTransparent;
}
