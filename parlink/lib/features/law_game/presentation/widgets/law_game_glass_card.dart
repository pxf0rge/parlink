import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';

class LawGameGlassCard extends StatelessWidget {
  const LawGameGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.onTap,
    this.borderColor,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final glow = glowColor;

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: LawGameColors.glass,
        border: Border.all(
          color: borderColor ?? LawGameColors.glassBorder,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: LawGameColors.brick.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
          if (glow != null)
            BoxShadow(
              color: glow.withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: card,
      ),
    );
  }
}
