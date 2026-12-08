import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class SharafBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const SharafBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (label: 'خانه', icon: Iconsax.home_2_copy, activeIcon: Iconsax.home_2),
      (label: 'مسائل', icon: Iconsax.document_text_1_copy, activeIcon: Iconsax.document_text_1),
      (label: 'همکاری‌ها', icon: Iconsax.hierarchy_copy, activeIcon: Iconsax.hierarchy_2),
      (label: 'من', icon: Iconsax.user_copy, activeIcon: Iconsax.user),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF4F8F6),
        border: Border(
          top: BorderSide(color: Color(0xFFDCE6E1), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = currentIndex == index;

              return InkWell(
                onTap: () => onTabSelected(index),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF08775F).withAlpha(25)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isSelected ? tab.activeIcon : tab.icon,
                          size: 22,
                          color: isSelected ? const Color(0xFF08775F) : const Color(0xFF6B8A7E),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tab.label,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                          color: isSelected ? const Color(0xFF08775F) : const Color(0xFF6B8A7E),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
