import 'package:flutter/material.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';
import 'package:parlink/features/rewards/domain/citizen_medal.dart';
import 'package:parlink/features/rewards/presentation/widgets/my_badges_sheet.dart';

enum HomeCivicScope { majlis, cityCouncil }

/// هدر خانه مطابق UI جدید — بدون خروج؛ با سوییچ مجلس/شورا و امتیاز.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.profile,
    required this.scope,
    required this.onScopeChanged,
    required this.onProfileTap,
    required this.onNotificationsTap,
    required this.points,
    required this.badgeCount,
    this.lifetimeEarned = 0,
    this.unreadNotifications = 0,
    super.key,
  });

  final UserProfileSummary profile;
  final HomeCivicScope scope;
  final ValueChanged<HomeCivicScope> onScopeChanged;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationsTap;
  final int points;
  final int badgeCount;
  final int lifetimeEarned;
  final int unreadNotifications;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final firstName = profile.userName.trim().split(RegExp(r'\s+')).firstWhere(
          (p) => p.isNotEmpty,
          orElse: () => 'شهروند',
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const BrandLogo.light(height: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'پارلینک',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      'ارتباط نزدیک‌تر با نمایندگان شما',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundIconButton(
                icon: ParlinkIcons.notification,
                onTap: onNotificationsTap,
                badgeCount: unreadNotifications,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ScopeSwitcher(scope: scope, onChanged: onScopeChanged),
          const SizedBox(height: 14),
          Semantics(
            identifier: SemanticsIds.homeProfile,
            label: 'پروفایل $firstName',
            button: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(18),
                child: Row(
                  children: [
                  _ProgressAvatar(
                    avatarUrl: profile.avatarUrl,
                    progress: profile.profileCompletionPercentage / 100,
                    lifetimeEarned:
                        lifetimeEarned > 0 ? lifetimeEarned : points,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'سلام، $firstName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (profile.isSharafUser) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryDark.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified,
                                  size: 12,
                                  color: AppColors.primaryDark,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  profile.sharafRoleTitle ?? 'شبکه نخبگان شرف',
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Text(
                            'ارتباط نزدیک‌تر، مشارکت بیشتر',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
          const SizedBox(height: 12),
          _PointsBadgesRow(points: points, badgeCount: badgeCount),
        ],
      ),
    );
  }
}

class _ScopeSwitcher extends StatelessWidget {
  const _ScopeSwitcher({required this.scope, required this.onChanged});

  final HomeCivicScope scope;
  final ValueChanged<HomeCivicScope> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ScopeChip(
              label: 'مجلس',
              selected: scope == HomeCivicScope.majlis,
              onTap: () => onChanged(HomeCivicScope.majlis),
            ),
          ),
          Expanded(
            child: _ScopeChip(
              label: 'شورای شهر',
              selected: scope == HomeCivicScope.cityCouncil,
              onTap: () => onChanged(HomeCivicScope.cityCouncil),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final identifier = label.contains('مجلس')
        ? SemanticsIds.homeScopeMajlis
        : SemanticsIds.homeScopeCouncil;
    return Semantics(
      identifier: identifier,
      label: label,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryDark : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressAvatar extends StatelessWidget {
  const _ProgressAvatar({
    required this.avatarUrl,
    required this.progress,
    this.lifetimeEarned = 0,
  });

  final String? avatarUrl;
  final double progress;
  final int lifetimeEarned;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              value: progress.clamp(0.08, 1),
              strokeWidth: 3,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              color: AppColors.primary,
            ),
          ),
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
            ),
            clipBehavior: Clip.antiAlias,
            child: avatarUrl == null
                ? const FeatureImage(asset: ParlinkGlyphs.account, size: 28)
                : AppCachedNetworkImage(
                    imageUrl: avatarUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const FeatureImage(
                      asset: ParlinkGlyphs.account,
                      size: 28,
                    ),
                  ),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: CitizenMedalBadge(
              lifetimeEarned: lifetimeEarned,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointsBadgesRow extends StatelessWidget {
  const _PointsBadgesRow({required this.points, required this.badgeCount});

  final int points;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatPill(
            icon: ParlinkIcons.award,
            iconColor: AppColors.accent,
            label: '${toPersianNumber(points)} امتیاز',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            identifier: SemanticsIds.homeStatBadges,
            label: 'مشاهده نشان‌ها',
            button: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => MyBadgesSheet.show(context),
                borderRadius: BorderRadius.circular(14),
                child: _StatPill(
                  icon: ParlinkIcons.medal,
                  iconColor: AppColors.primary,
                  label: '${toPersianNumber(badgeCount)} نشان',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          FeatureImage(
            asset: ParlinkGlyphs.forIcon(icon) ?? ParlinkGlyphs.award,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: SemanticsIds.homeNotifications,
      label: badgeCount > 0 ? 'اعلانات ($badgeCount اعلان جدید)' : 'اعلانات',
      button: true,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Material(
              color: AppColors.surface,
              shape:
                  const CircleBorder(side: BorderSide(color: AppColors.border)),
              clipBehavior: Clip.none,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Center(
                    child: FeatureImage(
                      asset: ParlinkGlyphs.forIcon(icon) ??
                          ParlinkGlyphs.notification,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -4,
                left: -4,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  padding: EdgeInsets.symmetric(
                    horizontal: badgeCount > 9 ? 5.5 : 0,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55DC2626),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeCount > 99
                        ? '۹۹+'
                        : toPersianDigits(badgeCount.toString()),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Vazirmatn',
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
}

/// Kept for profile completion prompts when profile is incomplete.
class HomeProfileCompletionBanner extends StatelessWidget {
  const HomeProfileCompletionBanner({
    required this.profile,
    required this.onTap,
    super.key,
  });

  final UserProfileSummary profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (profile.isProfileComplete || !profile.showProfileCompletionCard) {
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;
    final progress = profile.profileCompletionPercentage.clamp(0, 100) / 100;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'تکمیل پروفایل',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${toPersianNumber(profile.profileCompletionPercentage)}٪',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  profile.completionHint,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
