import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/rewards/data/points_store.dart';
import 'package:parlink/features/rewards/domain/citizen_medal.dart';
import 'package:parlink/features/rewards/domain/reward_models.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  final _store = PointsStore.instance;
  String? _redeemingId;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _store.refresh(withOffers: true);
    });
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  Future<void> _redeem(RewardOffer offer) async {
    if (!offer.available || _redeemingId != null) return;
    if (_store.balance < offer.pointsCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'امتیاز کافی نیست. برای این جایزه به ${toPersianNumber(offer.pointsCost)} امتیاز نیاز دارید.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('دریافت جایزه'),
        content: Text(
          'با کسر ${toPersianNumber(offer.pointsCost)} امتیاز، «${offer.title}» را دریافت می‌کنید؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _redeemingId = offer.id);
    try {
      final redemption = await _store.redeem(offer.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('جایزه آماده است'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(redemption.offerTitle),
              const SizedBox(height: 12),
              SelectableText(
                redemption.code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'این کد را کپی کنید و در سرویس ${offer.partnerLabel} استفاده کنید.',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: redemption.code));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('کپی کد'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('باشه'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('دریافت جایزه ناموفق بود. دوباره تلاش کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _redeemingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final offers = _store.offers.isNotEmpty ? _store.offers : RewardCatalog.all;
    final featured = offers.where((o) => o.featured && o.available).toList();
    final rest = offers.where((o) => !featured.any((f) => f.id == o.id)).toList();
    final balance = _store.balance;
    final lifetime = _store.lifetimeEarned > 0 ? _store.lifetimeEarned : balance;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: parlinkAppBar(
        context,
        title: 'جوایز',
        implyLeading: false,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _store.refresh(withOffers: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: _PointsHeroCard(
                  points: balance,
                  lifetimeEarned: lifetime,
                  loading: _store.isLoading && !_store.hasLoaded,
                ),
              ),
            ),
            if (featured.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                  child: Text(
                    'پیشنهادهای ویژه',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: featured.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final offer = featured[i];
                      return _FeaturedRewardCard(
                        offer: offer,
                        balance: balance,
                        busy: _redeemingId == offer.id,
                        onRedeem: () => _redeem(offer),
                      );
                    },
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Row(
                  children: [
                    Text(
                      'همه جوایز',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${toPersianNumber(rest.length)} مورد',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ...rest.map(
              (offer) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _RewardCard(
                    offer: offer,
                    balance: balance,
                    busy: _redeemingId == offer.id,
                    onRedeem: () => _redeem(offer),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }
}

class _PointsHeroCard extends StatelessWidget {
  const _PointsHeroCard({
    required this.points,
    required this.lifetimeEarned,
    this.loading = false,
  });

  final int points;
  final int lifetimeEarned;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final medal = CitizenMedal.forPoints(lifetimeEarned);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primaryDark,
            AppColors.primary.withValues(alpha: 0.92),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  ParlinkIcons.award,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'موجودی قابل خرج',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      loading ? '…' : toPersianNumber(points),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(medal.icon, size: 15, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      medal.shortTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'با بازی قوانین، پیشنهاد و حمایت امتیاز بگیرید و جوایز واقعی دریافت کنید.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedRewardCard extends StatelessWidget {
  const _FeaturedRewardCard({
    required this.offer,
    required this.balance,
    required this.onRedeem,
    this.busy = false,
  });

  final RewardOffer offer;
  final int balance;
  final VoidCallback onRedeem;
  final bool busy;

  Color get _accent => _partnerColor(offer.partner);

  @override
  Widget build(BuildContext context) {
    final canAfford = balance >= offer.pointsCost;
    return SizedBox(
      width: 220,
      child: SurfaceCard(
        padding: const EdgeInsets.all(14),
        radius: 18,
        onTap: offer.available && !busy ? onRedeem : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AccentIconBox(
                  icon: _partnerIcon(offer.partner),
                  color: _accent,
                  size: 40,
                  iconSize: 20,
                ),
                const Spacer(),
                if (offer.badge.isNotEmpty)
                  _Pill(label: offer.badge, color: _accent),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              offer.partnerLabel,
              style: TextStyle(
                color: _accent,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              offer.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
            ),
            const Spacer(),
            Row(
              children: [
                Icon(
                  ParlinkIcons.star,
                  size: 15,
                  color: canAfford ? AppColors.accent : AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  toPersianNumber(offer.pointsCost),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: canAfford
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                Text(
                  canAfford ? 'قابل دریافت' : 'امتیاز کم',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: canAfford ? AppColors.primary : AppColors.textMuted,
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

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.offer,
    required this.balance,
    required this.onRedeem,
    this.busy = false,
  });

  final RewardOffer offer;
  final int balance;
  final VoidCallback onRedeem;
  final bool busy;

  Color get _accent => _partnerColor(offer.partner);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canAfford = balance >= offer.pointsCost && offer.available;
    final progress = offer.pointsCost <= 0
        ? 1.0
        : (balance / offer.pointsCost).clamp(0.0, 1.0);

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      onTap: offer.available && !busy ? onRedeem : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AccentIconBox(
                icon: _partnerIcon(offer.partner),
                color: _accent,
                size: 48,
                iconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            offer.partnerLabel,
                            style: textTheme.labelMedium?.copyWith(
                              color: _accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (offer.badge.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _Pill(label: offer.badge, color: _accent),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offer.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            offer.subtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          if (offer.available) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: AppColors.border,
                color: canAfford ? AppColors.primary : AppColors.accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              canAfford
                  ? 'امتیاز کافی دارید'
                  : '${toPersianNumber(offer.pointsCost - balance)} امتیاز تا دریافت',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                ParlinkIcons.star,
                size: 17,
                color: offer.available ? AppColors.accent : AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                '${toPersianNumber(offer.pointsCost)} امتیاز',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: offer.available
                      ? AppColors.textPrimary
                      : AppColors.textMuted,
                ),
              ),
              if (offer.expiresInDays != null) ...[
                const SizedBox(width: 12),
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  '${toPersianNumber(offer.expiresInDays!)} روز',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: offer.available && !busy ? onRedeem : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      AppColors.divider.withValues(alpha: 0.7),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(offer.available ? 'دریافت' : 'به‌زودی'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

Color _partnerColor(RewardPartner partner) => switch (partner) {
      RewardPartner.filimo => const Color(0xFF6C3CE1),
      RewardPartner.hamrahAval => const Color(0xFF0B8F4F),
      RewardPartner.irancell => const Color(0xFFE6A800),
      RewardPartner.digikala => const Color(0xFFE91E63),
      RewardPartner.snapp => const Color(0xFF00A19A),
      RewardPartner.other => AppColors.primary,
    };

IconData _partnerIcon(RewardPartner partner) => switch (partner) {
      RewardPartner.filimo => Icons.movie_filter_rounded,
      RewardPartner.hamrahAval => Icons.wifi_tethering_rounded,
      RewardPartner.irancell => Icons.signal_cellular_alt_rounded,
      RewardPartner.digikala => Icons.shopping_bag_rounded,
      RewardPartner.snapp => Icons.local_taxi_rounded,
      RewardPartner.other => ParlinkIcons.award,
    };
