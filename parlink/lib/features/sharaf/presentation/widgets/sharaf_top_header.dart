import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';

/// هدر بالای پارلینک شرف، کاملاً منطبق با دموی زنده و اسکرین‌شات
/// https://parlinkapp.ir/sharaf/app/
class SharafTopHeader extends StatelessWidget {
  final SharafUserModel user;
  final SharafRole role;
  final int unreadNoticesCount;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;

  const SharafTopHeader({
    super.key,
    required this.user,
    required this.role,
    this.unreadNoticesCount = 0,
    this.onNotificationsTap,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final roleJob = role.jobFa.isNotEmpty ? role.jobFa : role.titleFa;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // راست: لوگوی پارلینک + کلمه پارلینک + بج طلایی شرف
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/sharaf/parlink-logo.png',
                        width: 30,
                        height: 30,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00A898),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.link_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'پارلینک',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9F0ED),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'شرف',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF008F82),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // چپ: آیکون پیام/اعلان یکدست با بدنه برنامه
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onNotificationsTap,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(220),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFDDE3E6)),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 17,
                            color: Color(0xFF00A898),
                          ),
                          if (unreadNoticesCount > 0)
                            Positioned(
                              top: 5,
                              right: 5,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8A317),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.2),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'لینکی بین شبکه راهبردی فرهیختگان و پارلمان · $roleJob',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF5A6570),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
