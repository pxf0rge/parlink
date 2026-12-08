import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/auth/presentation/widgets/province_city_pickers.dart';
import 'package:parlink/features/profile/data/profile_repository.dart';
import 'package:parlink/features/profile/domain/models/profile_interests.dart';

/// صفحه «حوزه و علاقه‌مندی‌ها» — شهر/حوزه انتخابیه + موضوعات پیگیری.
class InterestsPage extends StatefulWidget {
  const InterestsPage({super.key});

  @override
  State<InterestsPage> createState() => _InterestsPageState();
}

class _InterestsPageState extends State<InterestsPage> {
  final _repo = ProfileRepository();

  ProfileInterests? _data;
  CityOption? _selectedCity;
  final Set<String> _selectedTopics = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.fetchInterests();
      if (!mounted) return;
      setState(() {
        _data = data;
        _selectedTopics
          ..clear()
          ..addAll(data.topics);
        if (data.cityId != null) {
          _selectedCity = CityOption(
            id: data.cityId!,
            name: data.cityName ?? '',
            provinceId: data.provinceId ?? 0,
            province: data.province ?? '',
            electoralDistrict: data.electoralDistrict,
          );
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری ناموفق بود.';
      });
    }
  }

  Future<void> _save() async {
    if (_selectedCity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لطفاً شهر خود را انتخاب کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final updated = await _repo.updateInterests(
        cityId: _selectedCity!.id,
        topics: _selectedTopics.toList(),
      );
      if (!mounted) return;
      setState(() {
        _data = updated;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('حوزه و علاقه‌مندی‌ها ذخیره شد.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ذخیره ناموفق بود.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final district = _selectedCity?.electoralDistrict?.trim().isNotEmpty == true
        ? _selectedCity!.electoralDistrict!
        : (_data?.electoralDistrict?.trim().isNotEmpty == true
            ? _data!.electoralDistrict!
            : null);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'حوزه و علاقه‌مندی‌ها',
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: const BoxDecoration(
                            color: AppColors.backgroundAccent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_off_rounded,
                            size: 28,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          onPressed: _load,
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            // کارت خلاصه بالای صفحه
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    Color(0xFFE3F7F4),
                                    Color(0xFFD9F0ED),
                                    Color(0xFFDCEEFB),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.tune_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'شخصی‌سازی محتوای پارلینک',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        const Text(
                                          'حوزه انتخابیه و موضوعات مورد علاقه را برای نمایش دقیق‌تر اخبار و نمایندگان تنظیم کنید.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary,
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // کارت حوزه انتخابیه
                            SurfaceCard(
                              padding: const EdgeInsets.all(16),
                              radius: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const AccentIconBox(
                                        icon: Icons.location_on_rounded,
                                        color: AppColors.primary,
                                        size: 38,
                                        iconSize: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'شهر و حوزه انتخابیه',
                                              style: textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              'نمایندگان و مصوبات مرتبط با شهر شما نمایش داده می‌شوند.',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  ProvinceCityPickers(
                                    initialProvinceId: _data?.provinceId,
                                    initialCityId: _data?.cityId,
                                    onCityChanged: (city) =>
                                        setState(() => _selectedCity = city),
                                  ),
                                  if (district != null) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.backgroundAccent,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.28),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.verified_outlined,
                                            color: AppColors.primaryDark,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'حوزه انتخابیه شناسایی‌شده',
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                    color:
                                                        AppColors.textSecondary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  district,
                                                  style: textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.primaryDark,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // کارت موضوعات پیگیری
                            SurfaceCard(
                              padding: const EdgeInsets.all(16),
                              radius: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const AccentIconBox(
                                        icon: Icons.interests_rounded,
                                        color: AppColors.secondary,
                                        size: 38,
                                        iconSize: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'موضوعات پیگیری',
                                              style: textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              'حداکثر ۱۲ موضوع را انتخاب کنید.',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.backgroundAccent,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '${toPersianDigits('${_selectedTopics.length}')} / ۱۲',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final topic
                                          in _data?.availableTopics ??
                                              const <CivicTopic>[])
                                        FilterChip(
                                          label: Text(topic.label),
                                          selected: _selectedTopics
                                              .contains(topic.key),
                                          onSelected: (selected) {
                                            setState(() {
                                              if (selected) {
                                                if (_selectedTopics.length >=
                                                    12) {
                                                  return;
                                                }
                                                _selectedTopics.add(topic.key);
                                              } else {
                                                _selectedTopics
                                                    .remove(topic.key);
                                              }
                                            });
                                          },
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          selectedColor:
                                              AppColors.backgroundAccent,
                                          checkmarkColor: AppColors.primaryDark,
                                          labelStyle: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: _selectedTopics
                                                    .contains(topic.key)
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            color: _selectedTopics
                                                    .contains(topic.key)
                                                ? AppColors.primaryDark
                                                : AppColors.textSecondary,
                                          ),
                                          side: BorderSide(
                                            color: _selectedTopics
                                                    .contains(topic.key)
                                                ? AppColors.primary
                                                : AppColors.border,
                                          ),
                                          backgroundColor: AppColors.background,
                                        ),
                                    ],
                                  ),
                                  if (_selectedTopics.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: TextButton.icon(
                                        onPressed: () => setState(
                                            () => _selectedTopics.clear()),
                                        icon: const Icon(
                                          Icons.clear_all_rounded,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'پاک کردن انتخاب‌ها',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // نوار دکمه ذخیره پایین صفحه
                    SafeArea(
                      top: false,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            top: BorderSide(color: AppColors.divider),
                          ),
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'ذخیره تغییرات',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
