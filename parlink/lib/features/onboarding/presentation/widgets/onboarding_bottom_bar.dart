import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';

class OnboardingBottomBar extends StatelessWidget {
  const OnboardingBottomBar({
    required this.pageCount,
    required this.currentIndex,
    required this.buttonText,
    required this.onNext,
    required this.onSkip,
    this.showBack = false,
    this.onBack,
    super.key,
  });

  final int pageCount;
  final int currentIndex;
  final String buttonText;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final isLastPage = currentIndex == pageCount - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: List.generate(pageCount, (index) {
              // RTL: index 0 is the rightmost visually when using Row in RTL.
              final filled = index <= currentIndex;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  margin: EdgeInsetsDirectional.only(
                    start: index == 0 ? 0 : 5,
                  ),
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: filled
                        ? AppColors.primaryDark
                        : AppColors.primary.withValues(alpha: 0.16),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Text(
            '${toPersianDigits('${currentIndex + 1}')} از ${toPersianDigits('$pageCount')}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (showBack) ...[
                _CircleIconButton(
                  icon: Icons.chevron_right_rounded,
                  onPressed: onBack,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: _PrimaryButton(
                  label: buttonText,
                  isLastPage: isLastPage,
                  onPressed: onNext,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.isLastPage,
    required this.onPressed,
  });

  final String label;
  final bool isLastPage;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              isLastPage ? Icons.check_rounded : Icons.chevron_right_rounded,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primaryDark, size: 26),
        ),
      ),
    );
  }
}
