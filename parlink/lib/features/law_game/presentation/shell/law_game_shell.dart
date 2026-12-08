import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_theme.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_background.dart';

/// پوسته مشترک دنیای بازی: تم روشن ایرانی + پس‌زمینهٔ تصویری.
class LawGameShell extends StatelessWidget {
  const LawGameShell({
    super.key,
    required this.child,
    this.accent = LawGameColors.accent,
    this.animateBackground = true,
    this.backdrop = LawGameBackdrop.hub,
  });

  final Widget child;
  final Color accent;
  final bool animateBackground;
  final LawGameBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: LawGameTheme.light(),
      child: LawGameBackground(
        accent: accent,
        animate: animateBackground,
        backdrop: backdrop,
        child: child,
      ),
    );
  }
}

class LawGameErrorView extends StatelessWidget {
  const LawGameErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_tethering_error_rounded,
              size: 52,
              color: LawGameColors.accent,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: LawGameColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: LawGameColors.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
              ),
              child: const Text('تلاش مجدد'),
            ),
          ],
        ),
      ),
    );
  }
}

class LawGameEmptyView extends StatelessWidget {
  const LawGameEmptyView({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.travel_explore_rounded,
  });

  final String title;
  final String? subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: LawGameColors.textMuted),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: LawGameColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: LawGameColors.textMuted,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
