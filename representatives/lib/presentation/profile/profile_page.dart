import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/constants/app_info.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/brand_logo.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/feature_image.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/core/widgets/status_chip.dart';
import 'package:parlink_representatives/domain/models/representative.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/profile/edit_profile_page.dart';
import 'package:parlink_representatives/presentation/profile/settings_page.dart';
import 'package:parlink_representatives/presentation/promises/promises_page.dart';
import 'package:parlink_representatives/presentation/scoreboard/representative_scoreboard_page.dart';

/// پروفایل نماینده — چیدمان مشابه اپ شهروندان.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _logout(BuildContext context) async {
    final store = MockStore.instance;
    final confirmed = await confirmDialog(
      context,
      title: 'خروج از حساب',
      message: store.isOfficeChief
          ? 'آیا می‌خواهید از حساب مسئول دفتر خارج شوید؟'
          : 'آیا می‌خواهید از حساب نماینده خارج شوید؟',
      confirmLabel: 'خروج',
      destructive: true,
    );
    if (confirmed && context.mounted) {
      store.signOut();
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppInfo.appNameFa),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppInfo.taglineFa),
            const SizedBox(height: 12),
            Text(
              AppInfo.versionLabelFa,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final store = MockStore.instance;
        final rep = store.representative;
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
              children: [
                _PageHeader(
                  onAbout: () => _showAbout(context),
                  onSettings: () => _push(context, const SettingsPage()),
                ),
                const SizedBox(height: 14),
                _ProfileHero(
                  rep: rep,
                  roleLabel: store.sessionRole.label,
                  onEdit: () => _push(context, const EditProfilePage()),
                ),
                const SizedBox(height: 10),
                _ProfileMedalStrip(
                  store: store,
                  onTap: () =>
                      _push(context, const RepresentativeScoreboardPage()),
                ),
                const SizedBox(height: 12),
                _StatsStrip(
                  activities: store.activityCount,
                  promises: store.promises.length,
                  donePromises:
                      store.promises.where((p) => p.status.isDone).length,
                  onPromisesTap: () =>
                      _push(context, const PromisesPage()),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => _push(context, const EditProfilePage()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const FeatureImage(asset: ParlinkGlyphs.edit, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'ویرایش پروفایل',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const SectionHeader(title: 'اطلاعات حساب'),
                const SizedBox(height: 10),
                GroupCard(
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.badge_outlined,
                        label: 'نقش',
                        value: store.sessionRole.label,
                      ),
                      if (rep.period.trim().isNotEmpty)
                        _InfoRow(
                          icon: Icons.account_balance_rounded,
                          label: 'دوره نمایندگی',
                          value: rep.period,
                        ),
                      _InfoRow(
                        icon: Icons.map_outlined,
                        label: 'استان',
                        value: rep.province.trim().isEmpty
                            ? '—'
                            : rep.province,
                      ),
                      _InfoRow(
                        icon: Icons.location_city_rounded,
                        label: 'شهر',
                        value: rep.city.trim().isEmpty ? '—' : rep.city,
                      ),
                      _InfoRow(
                        icon: Icons.how_to_vote_outlined,
                        label: 'حوزه انتخابیه',
                        value: rep.district.isEmpty ? '—' : rep.district,
                        showDivider: store.isOfficeChief &&
                            (rep.supervisorFullName?.isNotEmpty ?? false),
                      ),
                      if (store.isOfficeChief &&
                          (rep.supervisorFullName?.isNotEmpty ?? false))
                        _InfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'نمایندهٔ بالادست',
                          value: rep.supervisorFullName!,
                          showDivider: false,
                        ),
                    ],
                  ),
                ),
                if (rep.committees.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'عضویت‌ها'),
                  const SizedBox(height: 10),
                  GroupCard(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final committee in rep.committees)
                            StatusChip(
                              label: committee,
                              colors: ChipColors.primary,
                              icon: Icons.groups_2_rounded,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (rep.bio.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'درباره'),
                  const SizedBox(height: 10),
                  InfoCard(
                    child: Text(
                      rep.bio,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.9,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const SectionHeader(title: 'حساب و تنظیمات'),
                const SizedBox(height: 10),
                GroupCard(
                  child: Column(
                    children: [
                      ActionTile(
                        asset: ParlinkGlyphs.edit,
                        title: 'ویرایش پروفایل',
                        subtitle: 'نام، ایمیل، دفتر و زندگینامه',
                        onTap: () => _push(context, const EditProfilePage()),
                      ),
                      ActionTile(
                        asset: ParlinkGlyphs.settings,
                        title: 'تنظیمات',
                        subtitle: 'اعلان‌ها، حریم خصوصی و تغییر رمز',
                        onTap: () => _push(context, const SettingsPage()),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => _logout(context),
                    borderRadius: BorderRadius.circular(18),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          FeatureImage(asset: ParlinkGlyphs.shield, size: 36),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'خروج از حساب',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE53935),
                                    fontSize: 15,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'پایان نشست فعلی روی این دستگاه',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_left_rounded,
                            color: Color(0xFFE53935),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const _AppAboutFooter(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.onAbout, required this.onSettings});

  final VoidCallback onAbout;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandLogo.light(height: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'حساب من',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
          ),
        ),
        _RoundIconButton(
          icon: Icons.info_outline_rounded,
          tooltip: 'درباره پارلینک',
          onTap: onAbout,
        ),
        const SizedBox(width: 8),
        _RoundIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'تنظیمات',
          onTap: onSettings,
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: AppColors.primaryDark),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.rep,
    required this.roleLabel,
    required this.onEdit,
  });

  final Representative rep;
  final String roleLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final chips = <Widget>[
      if (rep.phone.isNotEmpty)
        StatusChip(
          label: toPersianDigits(rep.phone),
          colors: ChipColors.info,
          icon: Icons.phone_outlined,
        ),
      if (rep.district.isNotEmpty)
        StatusChip(
          label: rep.district,
          colors: ChipColors.primary,
          icon: Icons.location_on_outlined,
        ),
      if (rep.period.isNotEmpty)
        StatusChip(
          label: rep.period,
          colors: ChipColors.amber,
          icon: Icons.account_balance_rounded,
        ),
    ];

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ParlAvatar(
                  initials: rep.initials,
                  imageUrl: rep.avatarUrl,
                  size: 72,
                  tintIndex: 0,
                  ring: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rep.fullName.isEmpty ? 'کاربر پارلینک' : rep.fullName,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rep.position.isEmpty ? roleLabel : rep.position,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(spacing: 6, runSpacing: 6, children: chips),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.activities,
    required this.promises,
    required this.donePromises,
    this.onPromisesTap,
  });

  final int activities;
  final int promises;
  final int donePromises;
  final VoidCallback? onPromisesTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            value: activities,
            label: 'فعالیت‌ها',
            icon: Icons.event_note_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: onPromisesTap,
            borderRadius: BorderRadius.circular(16),
            child: _StatCard(
              value: promises,
              label: 'وعده‌ها',
              icon: Icons.flag_outlined,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            value: donePromises,
            label: 'تکمیل‌شده',
            icon: Icons.task_alt_rounded,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    this.color,
  });

  final int value;
  final String label;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effective = color ?? AppColors.primaryDark;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: effective),
            const SizedBox(height: 4),
            Text(
              toPersianNumber(value),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: effective,
                  ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 10.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: AppColors.primaryDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 64, color: AppColors.divider),
      ],
    );
  }
}

class _AppAboutFooter extends StatelessWidget {
  const _AppAboutFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const BrandLogo.light(height: 40),
        const SizedBox(height: 10),
        Text(
          AppInfo.appNameFa,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          AppInfo.versionLabelFa,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textMuted,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          AppInfo.taglineFa,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.textMuted.withValues(alpha: 0.85),
              ),
        ),
      ],
    );
  }
}

class _EarnedBadge {
  const _EarnedBadge({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;
}

class _ProfileMedalStrip extends StatelessWidget {
  const _ProfileMedalStrip({required this.store, required this.onTap});

  final MockStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activities = store.activityCount;
    final donePromises = store.promises.where((p) => p.status.isDone).length;
    final closedRequests =
        store.requests.where((r) => r.status.isHandled).length;
    final contacts = store.contactRequests.length;
    final convs = store.conversations.length;
    final researchItems =
        store.researchFeedback.length + store.experiences.length;

    final int score = (activities * 5) +
        (donePromises * 10) +
        (closedRequests * 4) +
        (contacts * 6) +
        (convs * 2) +
        (researchItems * 6);

    final (tierTitle, tierColor, tierEmoji) = switch (score) {
      >= 100 => ('نشان طلایی عملکرد پارلمانی', const Color(0xFFD97706), '🥇'),
      >= 50 => ('نشان نقره‌ای عملکرد پارلمانی', const Color(0xFF64748B), '🥈'),
      >= 15 => ('نشان برنزی عملکرد پارلمانی', const Color(0xFFB45309), '🥉'),
      _ => ('نشان آغازگر شفافیت', AppColors.primaryDark, '🏅'),
    };

    final badges = <_EarnedBadge>[
      if (closedRequests >= 1)
        const _EarnedBadge(
          title: 'نماینده پاسخگو',
          icon: Icons.check_circle_outline_rounded,
          color: Color(0xFF00A898),
        ),
      if (activities >= 3 || donePromises >= 1)
        const _EarnedBadge(
          title: 'صدای شفاف',
          icon: Icons.campaign_outlined,
          color: Color(0xFF0080D8),
        ),
      if (contacts >= 1 || convs >= 2)
        const _EarnedBadge(
          title: 'مردمی‌ترین',
          icon: Icons.groups_outlined,
          color: Color(0xFF8B5CF6),
        ),
      if (researchItems >= 1)
        const _EarnedBadge(
          title: 'پژوهش‌محور',
          icon: Icons.psychology_outlined,
          color: Color(0xFF059669),
        ),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                tierColor.withValues(alpha: 0.12),
                AppColors.surface,
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tierColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tierColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(tierEmoji, style: const TextStyle(fontSize: 20)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tierTitle,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tierColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'امتیاز فعالیت درون‌برنامه‌ای: ${toPersianNumber(score)} امتیاز',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_left_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              if (badges.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: badges.map((b) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: b.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: b.color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(b.icon, size: 13, color: b.color),
                          const SizedBox(width: 4),
                          Text(
                            b.title,
                            style: textTheme.labelSmall?.copyWith(
                              color: b.color,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
