import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class LawGameHudBar extends StatelessWidget {
  const LawGameHudBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.xpLabel,
    this.streakLabel,
    this.backAtEnd = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final String? xpLabel;
  final String? streakLabel;
  final bool backAtEnd;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final backButton = _RoundIconButton(
      icon: Icons.arrow_forward_ios_rounded,
      onTap: onBack ?? () => Navigator.of(context).maybePop(),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(12, top + 6, 12, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: LawGameColors.card.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LawGameColors.glassBorder),
        ),
        child: Row(
          children: [
            if (!backAtEnd) ...[
              backButton,
              const SizedBox(width: 10),
            ] else
              const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: LawGameColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: LawGameColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (xpLabel != null) ...[
              const SizedBox(width: 8),
              _MiniChip(icon: Icons.bolt_rounded, label: xpLabel!, color: LawGameColors.gold),
            ],
            if (streakLabel != null) ...[
              const SizedBox(width: 6),
              _MiniChip(
                icon: Icons.local_fire_department_rounded,
                label: streakLabel!,
                color: LawGameColors.danger,
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: 6),
              trailing!,
            ],
            if (backAtEnd) ...[
              const SizedBox(width: 8),
              backButton,
            ],
          ],
        ),
      ),
    );
  }
}

class LawGameStatPill extends StatelessWidget {
  const LawGameStatPill({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = LawGameColors.accentSoft,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LawGameGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      borderRadius: 16,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: LawGameColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LawGameXpBar extends StatelessWidget {
  const LawGameXpBar({
    super.key,
    required this.level,
    required this.levelTitle,
    required this.totalXp,
    required this.xpToNextLevel,
  });

  final int level;
  final String levelTitle;
  final int totalXp;
  final int xpToNextLevel;

  double get _progress {
    if (xpToNextLevel <= 0) return 1;
    final earnedTowardNext = totalXp; // server sends remaining; approximate bar
    final span = totalXp + xpToNextLevel;
    if (span <= 0) return 0.08;
    return (earnedTowardNext / span).clamp(0.08, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return LawGameGlassCard(
      glowColor: LawGameColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LawGameColors.accentGradient,
                ),
                child: Text(
                  toPersianDigits('$level'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      levelTitle.isEmpty ? 'شهروند قانون‌دان' : levelTitle,
                      style: const TextStyle(
                        color: LawGameColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${toPersianDigits('$totalXp')} XP · ${toPersianDigits('$xpToNextLevel')} تا سطح بعد',
                      style: const TextStyle(
                        color: LawGameColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 10,
              backgroundColor: LawGameColors.voidLift.withValues(alpha: 0.55),
              valueColor: const AlwaysStoppedAnimation(LawGameColors.gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LawGameColors.glass,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: LawGameColors.textPrimary, size: 18),
        ),
      ),
    );
  }
}
