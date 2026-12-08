import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';

abstract final class HomeIconMapper {
  /// رنگ محوری هر کلید — هر بخش یک رنگ دارد تا UI تک‌رنگ نباشد.
  static Color accent(String? key) {
    return switch (key) {
      'gavel' => AppColors.moduleIndigo,
      'law' || 'menu_book' || 'description' || 'receipt_long' ||
      'edit_document' || 'draw' =>
        AppColors.moduleIndigo,
      'account_balance' => AppColors.primary,
      'groups' || 'groups_2' => AppColors.moduleViolet,
      'person_search' => AppColors.moduleTeal,
      'meeting_room' || 'videocam' => AppColors.moduleSky,
      'campaign' || 'volunteer' => AppColors.moduleOrange,
      'people' => AppColors.moduleGreen,
      'sports_esports' => AppColors.moduleViolet,
      'balance' || 'work' || 'family_restroom' => AppColors.moduleAmber,
      'apps' => AppColors.primary,
      _ => AppColors.moduleAccentFromSeed(key ?? ''),
    };
  }

  static IconData icon(String? key) {
    return switch (key) {
      'gavel' => Icons.gavel_rounded,
      'groups' => Icons.groups_outlined,
      'draw' => Icons.draw_outlined,
      'account_balance' => Icons.account_balance_outlined,
      'description' => Icons.description_outlined,
      'person_search' => Icons.person_search_outlined,
      'meeting_room' => Icons.meeting_room_outlined,
      'receipt_long' => Icons.receipt_long_outlined,
      'edit_document' => Icons.edit_document,
      'campaign' => Icons.campaign_outlined,
      'menu_book' => Icons.menu_book_outlined,
      'law' => Icons.menu_book_outlined,
      'apps' => Icons.apps_rounded,
      'sports_esports' => Icons.sports_esports_outlined,
      'people' => Icons.people_outline_rounded,
      'groups_2' => Icons.groups_2_outlined,
      'videocam' => Icons.videocam_outlined,
      'balance' => Icons.balance_rounded,
      'work' => Icons.work_outline_rounded,
      'family_restroom' => Icons.family_restroom_outlined,
      _ => Icons.arrow_circle_left_outlined,
    };
  }

  static IconData civicTypeIcon(String? type) {
    return switch (type) {
      'session' => Icons.meeting_room_outlined,
      'law' => Icons.receipt_long_outlined,
      'rep_activity' => Icons.person_search_outlined,
      'hot_suggestion' => Icons.local_fire_department_outlined,
      _ => Icons.newspaper_outlined,
    };
  }

  /// رنگ محوری هر نوع به‌روزرسانی مدنی.
  static Color civicTypeAccent(String? type) {
    return switch (type) {
      'session' => AppColors.moduleSky,
      'law' => AppColors.moduleIndigo,
      'rep_activity' => AppColors.moduleTeal,
      'hot_suggestion' => AppColors.moduleOrange,
      _ => AppColors.moduleGreen,
    };
  }
}
