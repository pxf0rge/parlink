import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/rewards/data/points_repository.dart';
import 'package:parlink_web/features/rewards/domain/reward_models.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  final _repository = PointsRepository();

  bool _loading = true;
  PointsBalance _balance = const PointsBalance(
    balance: 0,
    lifetimeEarned: 0,
    lifetimeSpent: 0,
    badgeCount: 0,
  );
  List<RewardOffer> _offers = const [];
  String? _redeemingId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _repository.fetchBalance(),
      _repository.fetchOffers(),
    ]);
    if (mounted) {
      setState(() {
        _balance = results[0] as PointsBalance;
        _offers = results[1] as List<RewardOffer>;
        _loading = false;
      });
    }
  }

  Future<void> _redeem(RewardOffer offer) async {
    if (!offer.available || _redeemingId != null) return;
    if (_balance.balance < offer.pointsCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'امتیاز کافی نیست. برای این جایزه به ${toPersianNumber(offer.pointsCost)} امتیاز نیاز دارید.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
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
              child: const Text('تأیید و دریافت کد'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _redeemingId = offer.id);
    try {
      final res = await _repository.redeem(offer.id);
      if (!mounted) return;
      setState(() {
        _balance = PointsBalance(
          balance: res.balance,
          lifetimeEarned: _balance.lifetimeEarned,
          lifetimeSpent: _balance.lifetimeSpent + res.redemption.pointsSpent,
          badgeCount: _balance.badgeCount,
        );
      });
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('جایزه شما آماده است!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(res.redemption.offerTitle),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryLight),
                  ),
                  child: Column(
                    children: [
                      SelectableText(
                        res.redemption.code,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                          letterSpacing: 1.5,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: res.redemption.code),
                          );
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('کد در کلیپ‌بورد کپی شد.')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('کپی کد هدیه'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'این کد را در هنگام ثبت سفارش در سایت یا اپ طرف قرارداد وارد نمایید.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('متوجه شدم'),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _redeemingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('جوایز و باشگاه شهروندی'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _loadData,
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // کارت بالانس امتیاز
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF00A898),
                                Color(0xFF008F82),
                                Color(0xFF0080D8),
                              ],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.stars_rounded,
                                    color: Colors.amberAccent,
                                    size: 32,
                                  ),
                                  const SizedBox(width: 10),
                                  const Text(
                                    'موجودی امتیاز مشارکت',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.military_tech_rounded,
                                          color: Colors.amberAccent,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${toPersianNumber(_balance.badgeCount)} نشان فعال',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${toPersianNumber(_balance.balance)} امتیاز',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  _buildStatPill(
                                    'کل امتیازات کسب‌شده',
                                    toPersianNumber(_balance.lifetimeEarned),
                                  ),
                                  const SizedBox(width: 12),
                                  _buildStatPill(
                                    'امتیازات مصرف‌شده',
                                    toPersianNumber(_balance.lifetimeSpent),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // تیتر جوایز
                        const Text(
                          'جوایز و تخفیف‌های قابل تبدیل',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'با ثبت پیشنهاد، شرکت در نظرسنجی و جلسات مجازی، امتیاز خود را افزایش داده و جوایز زیر را دریافت کنید.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // لیست پیشنهادها
                        ..._offers.map((offer) => _buildOfferCard(offer)),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildOfferCard(RewardOffer offer) {
    final canAfford = _balance.balance >= offer.pointsCost;
    final isBusy = _redeemingId == offer.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Center(
                child: Icon(
                  switch (offer.partner) {
                    RewardPartner.filimo => Icons.movie_outlined,
                    RewardPartner.hamrahAval => Icons.sim_card_outlined,
                    RewardPartner.irancell => Icons.signal_cellular_alt_rounded,
                    RewardPartner.digikala => Icons.shopping_bag_outlined,
                    RewardPartner.snapp => Icons.directions_car_outlined,
                    RewardPartner.other => Icons.card_giftcard_rounded,
                  },
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          offer.badge.isNotEmpty
                              ? offer.badge
                              : offer.partnerLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${toPersianNumber(offer.pointsCost)} امتیاز',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    offer.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    offer.subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: canAfford && offer.available
                            ? AppColors.primary
                            : Colors.grey.shade400,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                      ),
                      onPressed: (!canAfford || !offer.available || isBusy)
                          ? null
                          : () => _redeem(offer),
                      child: isBusy
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              !offer.available
                                  ? 'تکمیل موجودی'
                                  : (!canAfford
                                      ? 'امتیاز ناکافی'
                                      : 'دریافت جایزه'),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
