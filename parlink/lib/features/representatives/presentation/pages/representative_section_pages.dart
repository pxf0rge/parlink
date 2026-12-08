import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/representatives/data/office_chat_repository.dart';
import 'package:parlink/features/representatives/domain/models/office_chat_message.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';

export 'package:parlink/features/representatives/presentation/pages/representative_office_chat_page.dart';

/// صفحه خالی/نمایشی برای بخش‌های پروفایل نماینده.
class RepresentativeStubPage extends StatelessWidget {
  const RepresentativeStubPage({
    required this.title,
    required this.body,
    super.key,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: title),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
          ),
        ),
      ),
    );
  }
}

/// درباره نماینده و دفتر.
class RepresentativeAboutOfficePage extends StatelessWidget {
  const RepresentativeAboutOfficePage({
    required this.representative,
    this.publicIntro,
    this.domain,
    this.periodLabel,
    super.key,
  });

  final Representative representative;
  final String? publicIntro;
  final String? domain;
  final String? periodLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final intro = (publicIntro ?? '').trim();
    final specialty = (domain ?? '').trim();
    final period = (periodLabel ?? '').trim().isNotEmpty
        ? periodLabel!.trim()
        : (representative.periodNo > 0
            ? toPersianNumber(representative.periodNo)
            : '—');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'درباره نماینده و دفتر'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  representative.fullName,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  intro.isNotEmpty
                      ? intro
                      : 'معرفی نماینده هنوز توسط دفتر ثبت نشده است.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 16),
                _InfoLine(
                  label: 'استان',
                  value: representative.provinceName ?? '—',
                ),
                _InfoLine(
                  label: 'حوزه انتخابیه',
                  value: representative.electoralDistrict ?? '—',
                ),
                _InfoLine(
                  label: 'دوره مجلس',
                  value: period,
                ),
                _InfoLine(
                  label: 'حوزه تخصصی',
                  value: specialty.isNotEmpty ? specialty : 'هنوز ثبت نشده',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
