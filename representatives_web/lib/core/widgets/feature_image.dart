import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/constants/app_assets.dart';

/// Feature glyph paths — shared visual language with the Citizen app.
abstract final class ParlinkGlyphs {
  static const meeting = AppAssets.iconMeeting;
  static const chat = AppAssets.iconChat;
  static const people = AppAssets.iconPeople;
  static const poll = AppAssets.iconPoll;
  static const network = AppAssets.iconNetwork;
  static const suggestions = AppAssets.iconSuggestions;
  static const media = AppAssets.iconMedia;
  static const support = AppAssets.iconSupport;
  static const video = AppAssets.iconVideo;
  static const home = AppAssets.iconHome;
  static const participate = AppAssets.iconParticipate;
  static const followUp = AppAssets.iconFollowUp;
  static const account = AppAssets.iconAccount;
  static const book = AppAssets.iconBook;
  static const award = AppAssets.iconAward;
  static const notification = AppAssets.iconNotification;
  static const settings = AppAssets.iconSettings;
  static const location = AppAssets.iconLocation;
  static const edit = AppAssets.iconEdit;
  static const lawsAi = AppAssets.iconLawsAi;
  static const shield = AppAssets.iconShield;
  static const myRep = AppAssets.iconMyRep;
  static const createSuggestion = AppAssets.iconCreateSuggestion;
  static const lawGame = AppAssets.iconLawGame;
  static const housing = AppAssets.iconHousing;
  static const officeTraining = AppAssets.iconOfficeTraining;
  static const experienceTransfer = AppAssets.iconExperienceTransfer;

  static const bottomNav = <String>[
    people,
    followUp,
    home,
    settings,
    account,
  ];

  /// Maps representative dashboard quick-access keys to glyphs.
  static String forQuickKey(String key) => switch (key) {
        'peopleHub' => people,
        'requests' => followUp,
        'messages' => chat,
        'newActivity' => createSuggestion,
        'repSpace' => network,
        'lawExplorer' => lawsAi,
        'myField' => award,
        'publicPage' => myRep,
        'supportDesk' => support,
        'housing' => housing,
        'mediaRequests' => media,
        'officeTraining' => officeTraining,
        'experienceTransfer' => experienceTransfer,
        'executiveAgencies' => shield,
        'virtualSession' => video,
        'settings' => settings,
        _ => home,
      };
}

/// Flat transparent feature image without a colored plate.
class FeatureImage extends StatelessWidget {
  const FeatureImage({
    required this.asset,
    this.size = 40,
    this.opacity = 1,
    super.key,
  });

  final String asset;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.image_not_supported_outlined,
        size: size * 0.7,
        color: Colors.black38,
      ),
    );
    if (opacity >= 1) return image;
    return Opacity(opacity: opacity, child: image);
  }
}
