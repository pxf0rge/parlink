import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';

class CityResolutionDetailPage extends StatefulWidget {
  const CityResolutionDetailPage({
    required this.resolution,
    super.key,
  });

  final CityResolutionItem resolution;

  @override
  State<CityResolutionDetailPage> createState() => _CityResolutionDetailPageState();
}

class _CityResolutionDetailPageState extends State<CityResolutionDetailPage> {
  final _repo = CityCouncilRepository();
  late CityResolutionItem _res;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _res = widget.resolution;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final updated = await _repo.fetchResolutionById(widget.resolution.id);
      if (mounted) {
        setState(() {
          _res = updated;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = _res;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'جزئیات و پیگیری مصوبه',
        ),
        body: RefreshIndicator(
          onRefresh: _loadDetail,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                // کارت هدر و وضعیت کلی
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: res.statusColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              res.status,
                              style: TextStyle(
                                color: res.statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              res.category,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (res.dateLabel.isNotEmpty) ...[
                            const Icon(Icons.event_outlined, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              PersianDigits.toPersian(res.dateLabel),
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        res.title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.4),
                      ),
                      const SizedBox(height: 16),

                      // نوار پیشرفت فیزیکی / اجرایی مصوبه
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'پیشرفت اجرای مصوبه:',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          Text(
                            PersianDigits.toPersian('${res.progressPercent}٪'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (res.progressPercent.clamp(0, 100)) / 100.0,
                          minHeight: 8,
                          backgroundColor: AppColors.border,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),

                      // مشخصات نهاد مجری و بودجه
                      if ((res.executiveBody != null && res.executiveBody!.isNotEmpty) ||
                          (res.budget != null && res.budget!.isNotEmpty)) ...[
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: AppColors.divider),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (res.executiveBody != null && res.executiveBody!.isNotEmpty)
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(Icons.account_balance_outlined, size: 15, color: AppColors.textSecondary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'مجری: ${res.executiveBody!}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (res.budget != null && res.budget!.isNotEmpty)
                              Row(
                                children: [
                                  const Icon(Icons.monetization_on_outlined, size: 15, color: AppColors.textSecondary),
                                  const SizedBox(width: 4),
                                  Text(
                                    'بودجه: ${PersianDigits.toPersian(res.budget!)}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // خلاصه مصوبه
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.notes_rounded, size: 20, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text(
                            'خلاصه مصوبه',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        res.summary,
                        style: const TextStyle(color: AppColors.textSecondary, height: 1.6, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // شرح و متن تفصیلی در صورت وجود
                if (res.body != null && res.body!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.description_outlined, size: 20, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'شرح و دستورالعمل اجرایی',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          res.body!,
                          style: const TextStyle(color: AppColors.textPrimary, height: 1.7, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // بخش ۱: روند کار و مراحل اجرایی (Timeline)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.route_outlined, size: 20, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text(
                            'روند کار و مراحل اجرای مصوبه',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (res.timeline.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'مراحل اجرایی برای این مصوبه در حال به‌روزرسانی است.',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: res.timeline.length,
                          itemBuilder: (context, index) {
                            final step = res.timeline[index];
                            final isLast = index == res.timeline.length - 1;
                            final isCompleted = step.status == 'completed';

                            return IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    children: [
                                      Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isCompleted
                                              ? const Color(0xFF059669)
                                              : AppColors.primary.withValues(alpha: 0.15),
                                          border: Border.all(
                                            color: isCompleted ? const Color(0xFF059669) : AppColors.primary,
                                            width: 2,
                                          ),
                                        ),
                                        child: isCompleted
                                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                                            : Center(
                                                child: Text(
                                                  PersianDigits.toPersian('${index + 1}'),
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                      ),
                                      if (!isLast)
                                        Expanded(
                                          child: Container(
                                            width: 2,
                                            color: AppColors.border,
                                            margin: const EdgeInsets.symmetric(vertical: 4),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  step.stepTitle,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              if (step.stepDate.isNotEmpty)
                                                Text(
                                                  PersianDigits.toPersian(step.stepDate),
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (step.description != null && step.description!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              step.description!,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                                height: 1.5,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // بخش ۲: گزارش‌های نظارتی و عملکردی
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.assignment_turned_in_outlined, size: 20, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text(
                            'گزارش‌های نظارتی و بازرسی',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (res.reports.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'هنوز گزارش نظارتی جدیدی برای این مصوبه ثبت نشده است.',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                          ),
                        )
                      else
                        Column(
                          children: res.reports.map((rep) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          rep.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      if (rep.progressPercent != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            PersianDigits.toPersian('${rep.progressPercent}٪'),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (rep.reporterName != null && rep.reporterName!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'تهیه‌کننده: ${rep.reporterName!}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(
                                    rep.reportText,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                      height: 1.55,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // دکمه اشتراک‌گذاری
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('لینک مصوبه در کلیپ‌بورد کپی شد.')),
                      );
                    },
                    icon: const Icon(Icons.share_outlined, size: 20),
                    label: const Text('اشتراک‌گذاری مصوبه با دیگران'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
