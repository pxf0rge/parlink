import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';

/// تصاویر تخت شفاف امکانات — بدون پس‌زمینهٔ رنگی.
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

  static const bottomNav = <String>[
    support,
    participate,
    home,
    award,
    account,
  ];

  static String? forQuickAccessId(String id) => switch (id) {
        'meeting' => meeting,
        'create_suggestion' || 'suggestion' => createSuggestion,
        'reps' => people,
        'law_game' => lawGame,
        'people_network' => network,
        'community_suggestions' => suggestions,
        'my_representative' || 'my_rep' => myRep,
        'support' => support,
        'virtual_session' => video,
        'laws' || 'laws_simple' => book,
        'law_ai' || 'laws_ai' => lawsAi,
        'office_chat' => chat,
        'poll' => poll,
        'media' => media,
        _ => null,
      };

  static String? forIcon(IconData icon) {
    if (icon == ParlinkIcons.calendar) return meeting;
    if (icon == ParlinkIcons.chat) return chat;
    if (icon == ParlinkIcons.people) return people;
    if (icon == ParlinkIcons.chart) return poll;
    if (icon == ParlinkIcons.participate) return participate;
    if (icon == ParlinkIcons.lamp) return suggestions;
    if (icon == ParlinkIcons.mic) return media;
    if (icon == ParlinkIcons.folder) return support;
    if (icon == ParlinkIcons.video) return video;
    if (icon == ParlinkIcons.home) return home;
    if (icon == ParlinkIcons.followUp) return followUp;
    if (icon == ParlinkIcons.account) return account;
    if (icon == ParlinkIcons.book) return book;
    if (icon == ParlinkIcons.award || icon == ParlinkIcons.medal) {
      return award;
    }
    if (icon == ParlinkIcons.notification) return notification;
    if (icon == ParlinkIcons.settings) return settings;
    if (icon == ParlinkIcons.location) return location;
    if (icon == ParlinkIcons.edit) return edit;
    if (icon == ParlinkIcons.shield) return shield;
    return null;
  }
}

/// تصویر کوچک امکانات بدون پس‌زمینه.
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
