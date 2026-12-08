import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';

class SharafReviewerFeedbackCard extends StatelessWidget {
  final SharafFeedbackItem feedback;
  final VoidCallback? onReviseTap;

  const SharafReviewerFeedbackCard({
    super.key,
    required this.feedback,
    this.onReviseTap,
  });

  @override
  Widget build(BuildContext context) {
    final isRevise = feedback.decision == 'revision_requested';
    final isApproved = feedback.decision == 'approved';

    final bgColor = isRevise
        ? const Color(0xFFFEF3C7)
        : (isApproved ? const Color(0xFFD1FAE5) : const Color(0xFFEFF6FF));
    final borderColor = isRevise
        ? const Color(0xFFFCD34D)
        : (isApproved ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE));
    final textColor = isRevise
        ? const Color(0xFF92400E)
        : (isApproved ? const Color(0xFF065F46) : const Color(0xFF1E40AF));
    final iconData = isRevise
        ? Iconsax.warning_2_copy
        : (isApproved ? Iconsax.tick_circle_copy : Iconsax.message_copy);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(iconData, size: 20, color: textColor),
              const SizedBox(width: 8),
              Text(
                isRevise
                    ? 'درخواست اصلاحیه از سوی کارگروه'
                    : (isApproved ? 'تایید نهایی مشارکت' : 'بازخورد داور کارگروه'),
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const Spacer(),
              Text(
                feedback.reviewerRole,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textColor.withAlpha(200),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(200),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              feedback.feedbackText,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                height: 1.6,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
          if (isRevise && onReviseTap != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onReviseTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Iconsax.edit_copy, size: 16),
                label: const Text(
                  'ویرایش و ارسال نسخه اصلاح‌شده',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
