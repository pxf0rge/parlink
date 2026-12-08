import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class SharafRevisionBanner extends StatelessWidget {
  final int currentVersion;
  final String? reviewerComment;

  const SharafRevisionBanner({
    super.key,
    required this.currentVersion,
    this.reviewerComment,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Iconsax.edit_copy, color: Color(0xFFD97706), size: 22),
              const SizedBox(width: 10),
              Text(
                'حالت اصلاحیه: ثبت نگارش ${currentVersion + 1}',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF92400E),
                ),
              ),
            ],
          ),
          if (reviewerComment != null && reviewerComment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'بازخورد و نکات داور کارگروه:',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF78350F),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(180),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                reviewerComment!,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  height: 1.6,
                  color: Color(0xFF451A03),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
