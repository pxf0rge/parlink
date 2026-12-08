import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/law_game/data/law_game_repository.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/rewards/data/points_repository.dart';
import 'package:parlink/features/rewards/data/points_store.dart';
import 'package:parlink/features/rewards/domain/citizen_medal.dart';
import 'package:parlink/features/rewards/domain/points_ledger_entry.dart';
import 'package:parlink/features/rewards/presentation/pages/rewards_page.dart';

class MyPathAndBadgesPage extends StatefulWidget {
  const MyPathAndBadgesPage({super.key});

  @override
  State<MyPathAndBadgesPage> createState() => _MyPathAndBadgesPageState();
}

class _MyPathAndBadgesPageState extends State<MyPathAndBadgesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final PointsRepository _pointsRepo = PointsRepository();
  final LawGameRepository _lawGameRepo = LawGameRepository();
  final PointsStore _store = PointsStore.instance;

  bool _loadingLedger = true;
  String? _ledgerError;
  List<PointsLedgerEntry> _ledgerEntries = const [];

  bool _loadingBadges = true;
  String? _badgesError;
  List<LawGameBadge> _achievementBadges = const [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _store.addListener(_onStoreChanged);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadLedger(),
      _loadBadges(),
      _store.refresh(),
    ]);
  }

  Future<void> _loadLedger() async {
    setState(() {
      _loadingLedger = true;
      _ledgerError = null;
    });
    try {
      final entries = await _pointsRepo.fetchLedger(limit: 50);
      if (!mounted) return;
      setState(() {
        _ledgerEntries = entries;
        _loadingLedger = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ledgerError = 'بارگذاری لاگ امتیازات با خطا مواجه شد.';
        _loadingLedger = false;
      });
    }
  }

  Future<void> _loadBadges() async {
    setState(() {
      _loadingBadges = true;
      _badgesError = null;
    });
    try {
      final overview = await _lawGameRepo.fetchOverview();
      if (!mounted) return;
      setState(() {
        _achievementBadges = overview.badges;
        _loadingBadges = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _badgesError = 'بارگذاری نشان‌ها با خطا مواجه شد.';
        _loadingBadges = false;
      });
    }
  }

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.tryParse(raw.replaceAll(' ', 'T'));
      if (dt == null) return raw;
      final jalali = JalaliDates.format(dt);
      final time =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      return '$jalali · $time';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final balance = _store.balance;
    final lifetimeEarned =
        _store.lifetimeEarned > 0 ? _store.lifetimeEarned : balance;
    final currentMedal = CitizenMedal.forPoints(lifetimeEarned);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'مسیر و نشان‌های من',
        actions: [
          IconButton(
            tooltip: 'صندوق جوایز',
            icon: const Icon(ParlinkIcons.award, color: AppColors.primary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RewardsPage()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadAll,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: _HeroSummaryCard(
                  currentMedal: currentMedal,
                  lifetimeEarned: lifetimeEarned,
                  balance: balance,
                  badgeCount: _achievementBadges.isNotEmpty
                      ? _achievementBadges
                          .where((b) => b.earnedAt != null)
                          .length
                      : _store.badgeCount,
                  onRewardsTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RewardsPage()),
                  ),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarHeaderDelegate(
                TabBar(
                  controller: _tabController,
                  indicatorColor: AppColors.primary,
                  indicatorWeight: 3,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.receipt_long_rounded, size: 20),
                      text: 'لاگ امتیازات',
                    ),
                    Tab(
                      icon: Icon(Icons.military_tech_rounded, size: 20),
                      text: 'نشان‌ها و مدال‌ها',
                    ),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildLedgerTab(textTheme),
              _buildBadgesTab(textTheme, currentMedal, lifetimeEarned),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerTab(TextTheme textTheme) {
    if (_loadingLedger && _ledgerEntries.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_ledgerError != null && _ledgerEntries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                _ledgerError!,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _loadLedger,
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
        ),
      );
    }

    if (_ledgerEntries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 34,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'هنوز تراکنش امتیازی ثبت نشده است',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'با شرکت در بازی قوانین، ثبت و حمایت از پیشنهادها و تکمیل پروفایل، امتیاز کسب کنید.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: _ledgerEntries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = _ledgerEntries[index];
        final isCredit = entry.isCredit;
        final deltaText = isCredit
            ? '+${toPersianNumber(entry.delta)}'
            : '-${toPersianNumber(entry.delta.abs())}';
        final deltaColor =
            isCredit ? const Color(0xFF1B8755) : const Color(0xFFDC2626);
        final bgTint = isCredit
            ? const Color(0xFF1B8755).withValues(alpha: 0.1)
            : const Color(0xFFDC2626).withValues(alpha: 0.1);

        IconData entryIcon = isCredit
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded;
        if (entry.reason.contains('law_game')) {
          entryIcon = Icons.sports_esports_rounded;
        } else if (entry.reason.contains('profile')) {
          entryIcon = Icons.person_pin_rounded;
        } else if (entry.reason.contains('suggestion')) {
          entryIcon = Icons.lightbulb_rounded;
        } else if (entry.reason.contains('redeem')) {
          entryIcon = Icons.redeem_rounded;
        } else if (entry.reason.contains('daily')) {
          entryIcon = Icons.calendar_today_rounded;
        }

        return SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          radius: 16,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bgTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(entryIcon, color: deltaColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.label.isNotEmpty ? entry.label : 'فعالیت امتیازی',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(entry.createdAt),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    if (entry.balanceAfter > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        'موجودی بعد از تراکنش: ${toPersianNumber(entry.balanceAfter)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: bgTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      deltaText,
                      style: TextStyle(
                        color: deltaColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'امتیاز',
                      style: TextStyle(
                        color: deltaColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBadgesTab(
    TextTheme textTheme,
    CitizenMedal currentMedal,
    int lifetimeEarned,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // Section 1: Citizen Medals Ladder
        Row(
          children: [
            const Icon(
              Icons.military_tech_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'مسیر مدال‌های شهروندی',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'سطح شهروندی بر اساس کل امتیازهای کسب‌شدهٔ شما ارتقا می‌یابد.',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ...CitizenMedal.ladder.map((medal) {
          final isUnlocked = lifetimeEarned >= medal.minPoints;
          final isCurrent = currentMedal.tier == medal.tier;
          final remaining = medal.minPoints - lifetimeEarned;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCurrent
                      ? medal.color
                      : (isUnlocked
                          ? medal.color.withValues(alpha: 0.35)
                          : AppColors.border),
                  width: isCurrent ? 1.8 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                  if (isCurrent)
                    BoxShadow(
                      color: medal.color.withValues(alpha: 0.14),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? medal.color.withValues(alpha: 0.15)
                          : AppColors.textMuted.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      medal.icon,
                      color: isUnlocked ? medal.color : AppColors.textMuted,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              medal.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isUnlocked
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: medal.color,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'سطح فعلی',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'از ${toPersianNumber(medal.minPoints)} امتیاز به بالا',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    Icon(Icons.check_circle_rounded,
                        color: medal.color, size: 22)
                  else if (isUnlocked)
                    const Icon(Icons.check_circle_outline_rounded,
                        color: Color(0xFF1B8755), size: 22)
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline_rounded,
                            color: AppColors.textMuted, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${toPersianNumber(remaining)} امتیاز',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 20),
        // Section 2: Achievement Badges
        Row(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.accent,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'نشان‌های دستاورد',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            const Spacer(),
            if (!_loadingBadges)
              Text(
                '${toPersianNumber(_achievementBadges.where((b) => b.earnedAt != null).length)} از ${toPersianNumber(_achievementBadges.length)}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'نشان‌های حاصل از مشارکت، بازی قوانین و فعالیت‌های پارلینک.',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        if (_loadingBadges && _achievementBadges.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (_badgesError != null && _achievementBadges.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: TextButton(
                onPressed: _loadBadges,
                child: const Text('تلاش برای دریافت نشان‌ها'),
              ),
            ),
          )
        else if (_achievementBadges.isEmpty)
          SurfaceCard(
            padding: const EdgeInsets.all(20),
            radius: 16,
            child: Center(
              child: Text(
                'هنوز نشانی اضافه نشده است.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          )
        else
          ..._achievementBadges.map((badge) {
            final isEarned = badge.earnedAt != null;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: const EdgeInsets.all(14),
                radius: 16,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isEarned
                            ? AppColors.accent.withValues(alpha: 0.15)
                            : AppColors.textMuted.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.emoji_events_rounded,
                        color: isEarned ? AppColors.accent : AppColors.textMuted,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            badge.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: isEarned
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (badge.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              badge.description,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.35,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (badge.earnedAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'کسب شده در: ${_formatDateTime(badge.earnedAt!)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF1B8755),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (badge.xpBonus > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '+${toPersianNumber(badge.xpBonus)} XP',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.currentMedal,
    required this.lifetimeEarned,
    required this.balance,
    required this.badgeCount,
    required this.onRewardsTap,
  });

  final CitizenMedal currentMedal;
  final int lifetimeEarned;
  final int balance;
  final int badgeCount;
  final VoidCallback onRewardsTap;

  @override
  Widget build(BuildContext context) {
    final nextMin = currentMedal.nextMinPoints;
    double progress = 1.0;
    int remaining = 0;
    if (nextMin != null) {
      final currentBase = currentMedal.minPoints;
      final span = nextMin - currentBase;
      final currentInTier = lifetimeEarned - currentBase;
      progress = span > 0 ? (currentInTier / span).clamp(0.0, 1.0) : 1.0;
      remaining = (nextMin - lifetimeEarned).clamp(0, nextMin);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primaryDark,
            AppColors.primary.withValues(alpha: 0.94),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  currentMedal.icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سطح شهروندی شما',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentMedal.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onRewardsTap,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(ParlinkIcons.award, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'صندوق جوایز',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress to next tier
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    nextMin != null
                        ? '${toPersianNumber(remaining)} امتیاز تا مدال بعد'
                        : 'بالاترین سطح مدال شهروندی',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${toPersianNumber((progress * 100).toInt())}%',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  label: 'موجودی قابل خرج',
                  value: toPersianNumber(balance),
                  unit: 'امتیاز',
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                _StatItem(
                  label: 'کل امتیازات',
                  value: toPersianNumber(lifetimeEarned),
                  unit: 'امتیاز',
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                _StatItem(
                  label: 'نشان‌های کسب‌شده',
                  value: toPersianNumber(badgeCount),
                  unit: 'نشان',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              unit,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TabBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TabBarHeaderDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height + 1;

  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          tabBar,
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabBarHeaderDelegate oldDelegate) {
    return false;
  }
}
