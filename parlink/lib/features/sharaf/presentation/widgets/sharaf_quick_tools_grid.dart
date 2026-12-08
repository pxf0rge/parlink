import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafQuickToolsGrid extends StatelessWidget {
  final ValueChanged<String> onToolTap;

  const SharafQuickToolsGrid({
    super.key,
    required this.onToolTap,
  });

  @override
  Widget build(BuildContext context) {
    final tools = [
      (
        id: 'issues',
        title: 'مسائل کلان مجلس',
        desc: 'کاوش و اعلام آمادگی',
        icon: Iconsax.document_filter_copy,
        color: const Color(0xFF0284C7),
      ),
      (
        id: 'ai_studio',
        title: 'دستیار تقنینی هوش‌مصنوعی',
        desc: 'صورت‌بندی و نقد سیاستی',
        icon: Iconsax.magicpen_copy,
        color: const Color(0xFF8B5CF6),
      ),
      (
        id: 'parliament_pipeline',
        title: 'بسته‌های سیاستی مجلس',
        desc: 'خط لوله ۵ مرحله‌ای',
        icon: Iconsax.courthouse_copy,
        color: const Color(0xFF00A898),
      ),
      (
        id: 'evidence_board',
        title: 'تابلوی شواهد و گزارش‌ها',
        desc: 'پیوست‌ها و ارزیابی میدانی',
        icon: Iconsax.element_4_copy,
        color: const Color(0xFFE8A317),
      ),
      (
        id: 'member_management',
        title: 'مدیریت اعضا و ارتقای نقش',
        desc: 'تعیین و ترفیع نقش فرهیختگان',
        icon: Iconsax.user_tag_copy,
        color: const Color(0xFFE11D48),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'دسترسی سریع به ابزارهای راهبردی',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
          ),
          itemCount: tools.length,
          itemBuilder: (context, index) {
            final t = tools[index];
            return InkWell(
              onTap: () => onToolTap(t.id),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border.withAlpha(140)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: t.color.withAlpha(25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(t.icon, size: 20, color: t.color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      t.desc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
