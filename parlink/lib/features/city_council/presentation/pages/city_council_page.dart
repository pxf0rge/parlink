import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/city_council/presentation/pages/council_members_page.dart';
import 'package:parlink/features/city_council/presentation/pages/city_resolutions_page.dart';
import 'package:parlink/features/city_council/presentation/pages/council_suggestions_page.dart';

/// صفحهٔ معرفی شورای اسلامی شهر و مدیریت شهری متصل به داده‌های واقعی API
class CityCouncilPage extends StatefulWidget {
  const CityCouncilPage({this.cityId, super.key});

  final int? cityId;

  @override
  State<CityCouncilPage> createState() => _CityCouncilPageState();
}

class _CityCouncilPageState extends State<CityCouncilPage> {
  final _repo = CityCouncilRepository();
  late Future<CouncilInfo> _future;
  int? _currentCityId;

  @override
  void initState() {
    super.initState();
    _currentCityId = widget.cityId;
    _load();
  }

  void _load() {
    setState(() {
      _future = _repo.fetchCouncilMine(cityId: _currentCityId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'شورای اسلامی شهر',
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _load,
            ),
          ],
        ),
        body: FutureBuilder<CouncilInfo>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 48, color: AppColors.error),
                      const SizedBox(height: 12),
                      const Text(
                        'خطا در دریافت اطلاعات شورای شهر.',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('تلاش مجدد'),
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              );
            }

            final info = snapshot.data!;

            return RefreshIndicator(
              onRefresh: () async => _load(),
              color: AppColors.primary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  // ۳D Banner Header
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        Image.asset(
                          'assets/images/city_council/banner_city_hall_glass.png',
                          width: double.infinity,
                          height: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 150,
                            color: AppColors.primary.withValues(alpha: 0.15),
                          ),
                        ),
                        Container(
                          height: 150,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.75),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          alignment: Alignment.bottomRight,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  info.cityName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                info.termSubtitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Overview card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      info.overview,
                      style: textTheme.bodyMedium?.copyWith(height: 1.7),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Stats wrap
                  if (info.stats.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: info.stats.map((s) {
                        final (value, label, icon) = s;
                        return SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 48) / 2,
                          child: SurfaceCard(
                            padding: const EdgeInsets.all(14),
                            radius: 16,
                            child: Row(
                              children: [
                                Icon(icon, color: AppColors.moduleTeal, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        toPersianDigits(value),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                      Text(
                                        label,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 22),

                  // Actions row
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CouncilMembersPage(
                                  cityId: info.id > 0 ? info.id : null,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(ParlinkIcons.people, size: 18),
                          label: const Text('اعضای شورا'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.moduleTeal,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CityResolutionsPage(
                                  cityId: info.id > 0 ? info.id : null,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.gavel_rounded, size: 18),
                          label: const Text('مصوبات شهر'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            side: const BorderSide(color: AppColors.moduleTeal),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CouncilSuggestionsPage(
                              cityId: info.id > 0 ? info.id : null,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(ParlinkIcons.lamp, color: AppColors.moduleOrange, size: 18),
                      label: const Text(
                        'پیشنهادها و مطالبات شهروندان به شورا',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.moduleOrange),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Facts Section
                  Text(
                    'شورای شهر چه می‌کند؟',
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...info.facts.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SurfaceCard(
                        padding: const EdgeInsets.all(14),
                        radius: 16,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(f.icon, color: AppColors.moduleSky),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    f.body,
                                    style: const TextStyle(
                                      height: 1.55,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Commissions Section
                  Text(
                    'کمیسیون‌های تخصصی شورا',
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...info.commissions.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        tileColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        leading: const Icon(Icons.account_tree_outlined,
                            color: AppColors.moduleViolet),
                        title: Text(
                          c.title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(c.description),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
