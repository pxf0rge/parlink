import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('حوزه و علاقه‌مندی‌ها'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('تلاش دوباره'),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    Text(
                      'حوزه انتخابیه',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'با انتخاب شهر، حوزه انتخابیه شما مشخص می‌شود و محتوا/نمایندگان مرتبط‌تر نمایش داده می‌شوند.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ProvinceCityPickers(
                      initialProvinceId: _data?.provinceId,
                      initialCityId: _data?.cityId,
                      onCityChanged: (city) => setState(() => _selectedCity = city),
                    ),
                    if (district != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.map_outlined,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'حوزه انتخابیه',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    district,
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    Text(
                      'موضوعات پیگیری',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'موضوعاتی که برایتان مهم است را انتخاب کنید (حداکثر ۱۲ مورد).',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final topic in _data?.availableTopics ?? const <CivicTopic>[])
                          FilterChip(
                            label: Text(topic.label),
                            selected: _selectedTopics.contains(topic.key),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  if (_selectedTopics.length >= 12) return;
                                  _selectedTopics.add(topic.key);
                                } else {
                                  _selectedTopics.remove(topic.key);
                                }
                              });
                            },
                            selectedColor:
                                AppColors.primary.withValues(alpha: 0.18),
                            checkmarkColor: AppColors.primaryDark,
                            labelStyle: TextStyle(
                              fontWeight: _selectedTopics.contains(topic.key)
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: _selectedTopics.contains(topic.key)
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                            side: BorderSide(
                              color: _selectedTopics.contains(topic.key)
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            backgroundColor: AppColors.surface,
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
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
                                'ذخیره',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
