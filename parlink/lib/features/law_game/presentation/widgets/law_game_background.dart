import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';

/// حالت پس‌زمینهٔ تصویری دنیای بازی.
enum LawGameBackdrop {
  hub,
  road,
  soft,
}

/// پس‌زمینهٔ تصویری با تم معماری ایرانی + حرکت ملایم نور.
class LawGameBackground extends StatefulWidget {
  const LawGameBackground({
    super.key,
    required this.child,
    this.accent = LawGameColors.accent,
    this.animate = true,
    this.backdrop = LawGameBackdrop.hub,
  });

  final Widget child;
  final Color accent;
  final bool animate;
  final LawGameBackdrop backdrop;

  @override
  State<LawGameBackground> createState() => _LawGameBackgroundState();
}

class _LawGameBackgroundState extends State<LawGameBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  String get _asset => switch (widget.backdrop) {
        LawGameBackdrop.road => LawGameColors.roadPathAsset,
        LawGameBackdrop.hub => LawGameColors.hubBackgroundAsset,
        LawGameBackdrop.soft => LawGameColors.hubBackgroundAsset,
      };

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LawGameBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(gradient: LawGameColors.worldGradient),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = reduceMotion || !widget.animate ? 0.0 : _controller.value;
              return Transform.scale(
                scale: 1.04 + (t * 0.03),
                child: child,
              );
            },
            child: Image.asset(
              _asset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        // لایهٔ خوانایی قوی روی عکس تا متن‌ها کامل دیده شوند
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: LawGameColors.voidDeep.withValues(alpha: 0.42),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  LawGameColors.card.withValues(alpha: 0.78),
                  LawGameColors.voidDeep.withValues(alpha: 0.55),
                  LawGameColors.voidMid.withValues(alpha: 0.62),
                  LawGameColors.card.withValues(alpha: 0.88),
                ],
                stops: const [0, 0.28, 0.65, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: -40,
          left: -30,
          child: _SoftGlow(
            color: widget.accent.withValues(alpha: 0.14),
            size: 180,
          ),
        ),
        Positioned(
          bottom: 20,
          right: -40,
          child: _SoftGlow(
            color: LawGameColors.gold.withValues(alpha: 0.12),
            size: 160,
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _SoftGlow extends StatelessWidget {
  const _SoftGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
