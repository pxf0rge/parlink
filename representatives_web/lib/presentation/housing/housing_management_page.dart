import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/feature_image.dart';
import 'package:parlink_representatives_web/domain/models/support_desk.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/housing/housing_form_page.dart';

/// «مسکن‌ها» — منابع اسکانی که دفتر نماینده دستی ثبت می‌کند تا شهروندان از
/// اپ پارلینک روی آن‌ها درخواست اسکان بدهند.
class HousingManagementPage extends StatefulWidget {
  const HousingManagementPage({super.key});

  @override
  State<HousingManagementPage> createState() => _HousingManagementPageState();
}

class _HousingManagementPageState extends State<HousingManagementPage> {
  @override
  void initState() {
    super.initState();
    MockStore.instance.ensureSupportSynced();
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('مسکن‌ها'),
        actions: [
          IconButton(
            tooltip: 'تازه‌سازی',
            onPressed: () => store.refreshSupportFromServer(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addHousing(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_home_work_outlined),
        label: const Text(
          'افزودن مسکن',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final housings = store.housingResources;
          if (housings.isEmpty) {
            return const EmptyState(
              icon: Icons.home_work_outlined,
              title: 'هنوز مسکنی ثبت نشده',
              subtitle:
                  'مسکن‌هایی که معرفی می‌کنید (نام، آدرس، ظرفیت خالی و…) را اینجا اضافه کنید تا در اپ شهروندان نمایش داده شود.',
            );
          }
          return RefreshIndicator(
            onRefresh: store.refreshSupportFromServer,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: housings.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HousingCard(housing: housings[index]),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _addHousing(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HousingFormPage()),
    );
  }
}

class _HousingCard extends StatelessWidget {
  const _HousingCard({required this.housing});

  final HousingResource housing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final teal = const Color(0xFF0F766E);

    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const FeatureImage(
                  asset: ParlinkGlyphs.housing,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      housing.name,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      housing.locationLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (housing.isFull
                          ? AppColors.error.withValues(alpha: 0.1)
                          : teal.withValues(alpha: 0.1)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  housing.isFull
                      ? 'ظرفیت کامل'
                      : 'ظرفیت خالی: ${toPersianNumber(housing.capacity)} نفر',
                  style: textTheme.labelSmall?.copyWith(
                    color: housing.isFull ? AppColors.error : teal,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'آدرس: ${housing.address}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          if (housing.phone.isNotEmpty)
            Text(
              'تلفن: ${housing.phone}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (housing.costLabel.isNotEmpty)
                _MiniChip(label: 'هزینه: ${housing.costLabel}'),
              if (housing.eligibility.isNotEmpty)
                _MiniChip(label: 'شرایط: ${housing.eligibility}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
      ),
    );
  }
}