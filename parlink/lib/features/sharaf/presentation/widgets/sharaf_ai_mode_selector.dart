import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

/// مؤلفه انتخاب حالت هوش مصنوعی
/// منطبق با طراحی دمو در https://parlinkapp.ir/sharaf/app/
class SharafAiModeSelector extends StatelessWidget {
  final int selectedMode;
  final ValueChanged<int> onModeSelected;
  final List<String>? modeTitles;
  final List<IconData>? modeIcons;
  final bool showHeader;

  const SharafAiModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeSelected,
    this.modeTitles,
    this.modeIcons,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    if (modeTitles != null && modeTitles!.isNotEmpty) {
      final defaultIcons = [
        Icons.description_outlined,
        Icons.search_rounded,
        Icons.chat_bubble_outline_rounded,
      ];

      return Row(
        children: List.generate(modeTitles!.length, (i) {
          final isSelected = i == selectedMode;
          final title = modeTitles![i];
          final icon = (modeIcons != null && i < modeIcons!.length)
              ? modeIcons![i]
              : defaultIcons[i % defaultIcons.length];

          return Expanded(
            child: GestureDetector(
              onTap: () => onModeSelected(i),
              child: Container(
                margin: EdgeInsets.only(
                  left: i == modeTitles!.length - 1 ? 0 : 3,
                  right: i == 0 ? 0 : 3,
                ),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFEAF4FD) : Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF72A4C5) : const Color(0xFFDCE8EF),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFFB6D2E8).withAlpha(120),
                            blurRadius: 4,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: const Color(0xFF4C8FBC),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? const Color(0xFF245B83) : const Color(0xFF345963),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      );
    }

    // حالت پیش‌فرض برای سازگاری با تست‌های موجود
    final modes = [
      (
        mode: 0,
        title: 'صورت‌بندی مسئله',
        subtitle: 'تبدیل ایده به ابعاد تقنینی',
        icon: Iconsax.edit_2_copy,
      ),
      (
        mode: 1,
        title: 'ساختاربندی شواهد',
        subtitle: 'تنظیم داده و مستندات میدانی',
        icon: Iconsax.document_text_copy,
      ),
      (
        mode: 2,
        title: 'نقد و مرور سیاستی',
        subtitle: 'شناسایی خلاءها و پیامدها',
        icon: Iconsax.judge_copy,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          const Text(
            'حالت دستیار هوش مصنوعی',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: modes.map((m) {
            final isSelected = m.mode == selectedMode;
            return Expanded(
              child: GestureDetector(
                onTap: () => onModeSelected(m.mode),
                child: Container(
                  margin: EdgeInsets.only(
                    left: m.mode == 2 ? 0 : 6,
                    right: m.mode == 0 ? 0 : 6,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF8B5CF6) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF7C3AED) : AppColors.border.withAlpha(140),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF8B5CF6).withAlpha(50),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        m.icon,
                        size: 20,
                        color: isSelected ? Colors.white : const Color(0xFF6B7280),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m.title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 9,
                          color: isSelected ? Colors.white70 : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
