import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_reviewer_feedback_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_version_timeline.dart';

class SharafRecordCard extends StatelessWidget {
  final SharafRecordModel record;
  final VoidCallback? onRefreshNeeded;
  final SharafRepository? repository;

  const SharafRecordCard({
    super.key,
    required this.record,
    this.onRefreshNeeded,
    this.repository,
  });

  Color get _statusColor {
    switch (record.status) {
      case 'draft':
        return const Color(0xFF4B5563);
      case 'packet_ready':
        return const Color(0xFF047857);
      case 'approved':
        return const Color(0xFF059669);
      case 'revise_requested':
        return const Color(0xFFD97706);
      case 'reviewing':
        return const Color(0xFF7C3AED);
      case 'submitted':
      default:
        return const Color(0xFF2563EB);
    }
  }

  String get _statusText {
    switch (record.status) {
      case 'draft':
        return 'پیش‌نویس · ارسال‌نشده';
      case 'packet_ready':
        return 'تلفیق در بسته مجلس 🏛';
      case 'approved':
        return 'تایید نهایی کارگروه';
      case 'revise_requested':
        return 'نیازمند اعمال اصلاحات';
      case 'reviewing':
        return 'در حال ارزیابی کارگروه';
      case 'submitted':
      default:
        return 'ارسال‌شده به دبیرخانه';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: record.isReviseRequested
              ? const Color(0xFFFCD34D)
              : (record.isDraft
                  ? const Color(0xFF9CA3AF)
                  : AppColors.border.withAlpha(140)),
          width: record.isReviseRequested ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _statusColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _statusColor.withAlpha(50)),
                      ),
                      child: Text(
                        _statusText,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _statusColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'نگارش ${record.version}',
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Iconsax.document_text_copy, size: 18, color: AppColors.textMuted),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            record.title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),

          if (record.issueTitle != null) ...[
            const SizedBox(height: 4),
            Text(
              'مسئله مرتبط: ${record.issueTitle}',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],

          // پیوست فایل یا تصویر (در صورت وجود)
          if (record.hasAttachment) ...[
            const SizedBox(height: 10),
            SharafAttachmentTile(
              attachmentUrl: record.attachmentUrl,
              attachmentName: record.attachmentName,
              attachmentSize: record.attachmentSize,
              compact: true,
            ),
          ],

          // Feedback card if revision requested or feedbacks exist
          if (record.feedbacks.isNotEmpty) ...[
            const SizedBox(height: 12),
            SharafReviewerFeedbackCard(
              feedback: record.feedbacks.last,
              onReviseTap: record.isReviseRequested
                  ? () async {
                      await SharafNav.push(
                        context,
                        SharafFormScreen(
                          issueId: record.issueId,
                          issueTitle: record.issueTitle ?? '',
                          editingRecord: record,
                          returnToPreviousOnSubmit: true,
                          repository: repository,
                        ),
                      );
                      onRefreshNeeded?.call();
                    }
                  : null,
            ),
          ],

          // Version history
          if (record.versions.length > 1) ...[
            const SizedBox(height: 12),
            SharafVersionTimeline(versions: record.versions),
          ],

          // دکمه ویرایش پیش‌نویس و ارسال نهایی
          if (record.isDraft) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await SharafNav.push(
                    context,
                    SharafFormScreen(
                      issueId: record.issueId,
                      issueTitle: record.issueTitle ?? '',
                      editingRecord: record,
                      returnToPreviousOnSubmit: true,
                      repository: repository,
                    ),
                  );
                  onRefreshNeeded?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF08775F),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Iconsax.edit_2, size: 16),
                label: const Text(
                  'ویرایش پیش‌نویس و ارسال',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],

          // Action button if revise requested and no feedback card with button
          if (record.isReviseRequested && record.feedbacks.isEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await SharafNav.push(
                    context,
                    SharafFormScreen(
                      issueId: record.issueId,
                      issueTitle: record.issueTitle ?? '',
                      editingRecord: record,
                      returnToPreviousOnSubmit: true,
                      repository: repository,
                    ),
                  );
                  onRefreshNeeded?.call();
                },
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
