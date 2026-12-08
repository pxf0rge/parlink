import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafDynamicFieldBuilder extends StatelessWidget {
  final String kind;
  final Map<String, TextEditingController> controllers;
  final bool privacyConsentValue;
  final ValueChanged<bool>? onPrivacyConsentChanged;

  const SharafDynamicFieldBuilder({
    super.key,
    required this.kind,
    required this.controllers,
    this.privacyConsentValue = false,
    this.onPrivacyConsentChanged,
  });

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case 'pilot':
        return Column(
          children: [
            _buildField('pilot_scale', 'مقیاس اجرا و جامعه آزمایشی *', 2, Iconsax.hierarchy_copy),
            _buildField('kpis', 'شاخص‌های کلیدی عملکرد (KPIs) *', 2, Iconsax.status_up_copy),
            _buildField('cost_risk_estimate', 'برآورد هزینه و تحلیل ریسک‌های اجرایی *', 3, Iconsax.money_copy),
          ],
        );
      case 'lesson':
        return Column(
          children: [
            _buildField('regulatory_bottleneck', 'چالش اجرایی یا خلأ مقرراتی شناسایی‌شده *', 2, Iconsax.warning_2_copy),
            _buildField('field_experience', 'شرح تجربه عملیاتی و میدانی در دستگاه/صنعت *', 3, Iconsax.briefcase_copy),
            _buildField('reform_proposal', 'پیشنهاد مشخص جهت اصلاح آیین‌نامه یا ماده قانونی *', 3, Iconsax.judge_copy),
          ],
        );
      case 'field':
        return Column(
          children: [
            _buildField('location', 'محدوده جغرافیایی و بافت منطقه مورد بررسی *', 1, Iconsax.location_copy),
            _buildField('evidence_text', 'شواهد میدانی، مشاهدات و روایت مسئله *', 3, Iconsax.document_copy),
            _buildField('social_impact', 'پیامدهای اجتماعی ملموس بر جامعه محلی *', 2, Iconsax.people_copy),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: privacyConsentValue ? AppColors.primary : AppColors.error),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: privacyConsentValue,
                    activeColor: AppColors.primaryDark,
                    onChanged: (v) => onPrivacyConsentChanged?.call(v ?? false),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'تایید می‌کنم که این گزارش و پیوست‌های آن حاوی اطلاعات شناسایی محرمانه اشخاص نیست.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case 'question':
        return Column(
          children: [
            _buildField('target_ministry', 'دستگاه اجرایی یا وزارتخانه متولی *', 1, Iconsax.buildings_copy),
            _buildField('inquiry_questions', 'پرسش‌های کلیدی و محورهای استعلام رسانه‌ای *', 3, Iconsax.message_question_copy),
            _buildField('transparency_rationale', 'ضرورت شفاف‌سازی و منافع عمومی طرح سوال *', 2, Iconsax.shield_tick_copy),
          ],
        );
      case 'mission':
        return Column(
          children: [
            _buildField('mission_number', 'کد یا شماره مأموریت *', 1, Iconsax.code_copy),
            _buildField('creative_solution', 'راه‌حل خلاقانه و گام‌های عملیاتی حل مسئله *', 4, Iconsax.lamp_on_copy),
          ],
        );
      case 'assignment':
        return Column(
          children: [
            _buildField('research_task', 'عنوان و شرح تسک پژوهشی *', 2, Iconsax.book_1_copy),
            _buildField('summary_findings', 'یافته‌های کلیدی، مراجع و نتیجه‌گیری *', 4, Iconsax.document_text_copy),
          ],
        );
      case 'research':
      default:
        return Column(
          children: [
            _buildField('methodology', 'روش‌شناسی پژوهش و چارچوب تحلیلی *', 2, Iconsax.hierarchy_square_copy),
            _buildField('key_evidence', 'شواهد کلیدی، داده‌های آماری و مراجع *', 3, Iconsax.chart_copy),
            _buildField('policy_recommendation', 'پیشنهاد سیاستی، تقنینی و الحاقیه به قانون *', 3, Iconsax.courthouse_copy),
          ],
        );
    }
  }

  Widget _buildField(String key, String label, int maxLines, IconData icon) {
    final controller = controllers[key] ??= TextEditingController();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
          prefixIcon: Icon(icon, color: AppColors.primaryDark),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.border.withAlpha(160)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.border.withAlpha(160)),
          ),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) {
            return 'این فیلد الزامی است';
          }
          return null;
        },
      ),
    );
  }
}
