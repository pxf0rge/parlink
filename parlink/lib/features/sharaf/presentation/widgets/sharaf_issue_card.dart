import 'package:flutter/material.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';

/// ویجت کارت مسئله در پارلینک شرف، طراحی دقیقاً منطبق با وب‌سایت دمو و اسکرین‌شات
class SharafIssueCard extends StatelessWidget {
  final SharafIssueModel issue;
  final VoidCallback onTap;
  final String? roleReason;

  const SharafIssueCard({
    super.key,
    required this.issue,
    required this.onTap,
    this.roleReason,
  });

  String? _statusLabel(String? joinStatus) {
    return switch (joinStatus) {
      'accepted' => 'عضو کارگروه',
      'pending' => 'در انتظار تأیید',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final resolvedBackendReason = issue.roleReasonFa?.trim();
    final reasonText = (resolvedBackendReason != null && resolvedBackendReason.isNotEmpty)
        ? resolvedBackendReason
        : (roleReason ?? 'پژوهش و شواهد لازم برای تصمیم');
    final statusLabel = _statusLabel(issue.userJoinStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCECE3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08125341),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // برچسب موضوع / کمیسیون مسئله و وضعیت عضویت کاربر
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDF4EE),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    issue.commissionName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF42624F),
                    ),
                  ),
                ),
              ),
              if (statusLabel != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: issue.userJoinStatus == 'accepted'
                        ? const Color(0xFFE6F4F0)
                        : const Color(0xFFFFF8E6),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: issue.userJoinStatus == 'accepted'
                          ? const Color(0xFFBCE1D4)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: issue.userJoinStatus == 'accepted'
                          ? const Color(0xFF00A898)
                          : const Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // زیرنویس تناسب با نقش
          Text(
            'مناسب نقش شما: $reasonText',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 10.5,
              color: Color(0xFF6A807B),
            ),
          ),
          const SizedBox(height: 6),

          // عنوان مسئله
          Text(
            issue.titleFa,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 6),

          // خلاصه و شرح مسئله
          if (issue.summaryFa != null && issue.summaryFa!.isNotEmpty) ...[
            Text(
              issue.summaryFa!,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: Color(0xFF5A6570),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
          ],

          // نشان‌های مهارت و نیازمندی‌ها (Skills Chips)
          if (issue.skills.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: issue.skills.map((skill) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6F3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5EDE8)),
                  ),
                  child: Text(
                    skill,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF42624F),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          // دکمه مشاهده مسئله
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF00A898),
                side: const BorderSide(color: Color(0xFFCCDCD0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                'مشاهدهٔ مسئله',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00A898),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
