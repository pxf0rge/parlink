import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';

enum LawGameButtonVariant { primary, ghost, gold }

class LawGameButton extends StatefulWidget {
  const LawGameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconAfter = false,
    this.variant = LawGameButtonVariant.primary,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool iconAfter;
  final LawGameButtonVariant variant;
  final bool expanded;

  @override
  State<LawGameButton> createState() => _LawGameButtonState();
}

class _LawGameButtonState extends State<LawGameButton> {
  bool _pressed = false;

  Color get _foregroundColor => switch (widget.variant) {
        LawGameButtonVariant.gold => LawGameColors.textPrimary,
        LawGameButtonVariant.ghost => LawGameColors.accent,
        LawGameButtonVariant.primary => Colors.white,
      };

  Widget _buildIcon(IconData icon) => Icon(
        icon,
        color: _foregroundColor,
        size: 20,
      );

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduce = lawGameReduceMotion(context);
    final child = AnimatedScale(
      scale: _pressed && !reduce ? 0.96 : 1,
      duration: lawGameAnim(
        context,
        normal: const Duration(milliseconds: 90),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: !enabled
              ? null
              : switch (widget.variant) {
                  LawGameButtonVariant.primary => LawGameColors.accentGradient,
                  LawGameButtonVariant.gold => LawGameColors.goldGradient,
                  LawGameButtonVariant.ghost => null,
                },
          color: switch (widget.variant) {
            LawGameButtonVariant.ghost => LawGameColors.glass,
            _ => enabled ? null : LawGameColors.voidLift,
          },
          border: widget.variant == LawGameButtonVariant.ghost
              ? Border.all(color: LawGameColors.glassBorder)
              : null,
          boxShadow: !enabled || widget.variant == LawGameButtonVariant.ghost
              ? null
              : [
                  BoxShadow(
                    color: (widget.variant == LawGameButtonVariant.gold
                            ? LawGameColors.gold
                            : LawGameColors.accent)
                        .withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              mainAxisSize:
                  widget.expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null && !widget.iconAfter) ...[
                  _buildIcon(widget.icon!),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: !enabled
                          ? LawGameColors.textMuted
                          : _foregroundColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
                if (widget.icon != null && widget.iconAfter) ...[
                  const SizedBox(width: 8),
                  _buildIcon(widget.icon!),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final button = Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                LawGameFeedback.tap();
                widget.onPressed?.call();
              }
            : null,
        child: child,
      ),
    );

    return widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
