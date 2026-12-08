import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';

/// سطح‌بندی شهروندان بر اساس امتیاز کسب‌شدهٔ مادام‌العمر (نه موجودی فعلی).
enum CitizenMedalTier {
  sprout,
  bronze,
  silver,
  gold,
  ruby,
  diamond,
  legend,
}

class CitizenMedal {
  const CitizenMedal({
    required this.tier,
    required this.title,
    required this.shortTitle,
    required this.minPoints,
    required this.color,
    required this.icon,
    this.nextMinPoints,
  });

  final CitizenMedalTier tier;
  final String title;
  final String shortTitle;
  final int minPoints;
  final Color color;
  final IconData icon;
  final int? nextMinPoints;

  int? get pointsToNext {
    final next = nextMinPoints;
    if (next == null) return null;
    return next;
  }

  static const List<CitizenMedal> ladder = [
    CitizenMedal(
      tier: CitizenMedalTier.sprout,
      title: 'جوانه پارلینک',
      shortTitle: 'جوانه',
      minPoints: 0,
      nextMinPoints: 50,
      color: Color(0xFF2E7D4F),
      icon: Icons.eco_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.bronze,
      title: 'مدال برنز',
      shortTitle: 'برنز',
      minPoints: 50,
      nextMinPoints: 200,
      color: Color(0xFFB87333),
      icon: Icons.military_tech_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.silver,
      title: 'مدال نقره',
      shortTitle: 'نقره',
      minPoints: 200,
      nextMinPoints: 500,
      color: Color(0xFF7A8799),
      icon: Icons.military_tech_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.gold,
      title: 'مدال طلا',
      shortTitle: 'طلا',
      minPoints: 500,
      nextMinPoints: 1200,
      color: Color(0xFFC9A227),
      icon: Icons.workspace_premium_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.ruby,
      title: 'مدال یاقوت',
      shortTitle: 'یاقوت',
      minPoints: 1200,
      nextMinPoints: 2500,
      color: Color(0xFFC62828),
      icon: Icons.diamond_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.diamond,
      title: 'مدال الماس',
      shortTitle: 'الماس',
      minPoints: 2500,
      nextMinPoints: 5000,
      color: Color(0xFF0288D1),
      icon: Icons.diamond_rounded,
    ),
    CitizenMedal(
      tier: CitizenMedalTier.legend,
      title: 'افسانه پارلینک',
      shortTitle: 'افسانه',
      minPoints: 5000,
      nextMinPoints: null,
      color: Color(0xFF6A1B9A),
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  /// [lifetimeEarned] مجموع امتیازهای کسب‌شده (حتی اگر خرج شده باشند).
  static CitizenMedal forPoints(int lifetimeEarned) {
    final pts = lifetimeEarned < 0 ? 0 : lifetimeEarned;
    CitizenMedal current = ladder.first;
    for (final m in ladder) {
      if (pts >= m.minPoints) {
        current = m;
      }
    }
    return current;
  }

  int remainingToNext(int lifetimeEarned) {
    final next = nextMinPoints;
    if (next == null) return 0;
    final left = next - lifetimeEarned;
    return left < 0 ? 0 : left;
  }
}

/// چیپ مدال با عنوان (برای جاهایی که متن لازم است).
class CitizenMedalChip extends StatelessWidget {
  const CitizenMedalChip({
    required this.lifetimeEarned,
    this.compact = false,
    super.key,
  });

  final int lifetimeEarned;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final medal = CitizenMedal.forPoints(lifetimeEarned);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: medal.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: medal.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(medal.icon, size: compact ? 14 : 16, color: medal.color),
          const SizedBox(width: 5),
          Text(
            compact ? medal.shortTitle : medal.title,
            style: TextStyle(
              color: medal.color,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// فقط آیکون مدال — برای گوشهٔ پایین راست آواتار پروفایل.
class CitizenMedalBadge extends StatelessWidget {
  const CitizenMedalBadge({
    required this.lifetimeEarned,
    this.size = 22,
    super.key,
  });

  final int lifetimeEarned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final medal = CitizenMedal.forPoints(lifetimeEarned);
    return Tooltip(
      message: medal.title,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: medal.color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(
          medal.icon,
          size: size * 0.55,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// نمایش کوچک «تا سطح بعد» — اختیاری.
String citizenMedalProgressHint(int lifetimeEarned) {
  final medal = CitizenMedal.forPoints(lifetimeEarned);
  final left = medal.remainingToNext(lifetimeEarned);
  if (medal.nextMinPoints == null) {
    return 'بالاترین سطح مدال';
  }
  final next = CitizenMedal.ladder.firstWhere(
    (m) => m.minPoints == medal.nextMinPoints,
  );
  return '${toPersianNumber(left)} امتیاز تا ${next.shortTitle}';
}

/// رنگ پشتیبان اگر جایی AppColors لازم باشد.
Color get citizenMedalFallbackColor => AppColors.primary;
