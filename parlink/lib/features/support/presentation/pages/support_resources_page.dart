import 'package:flutter/material.dart';
import 'package:parlink/core/constants/iran_locations.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/support/data/support_store.dart';
import 'package:parlink/features/support/domain/support_models.dart';

/// فهرست منابع حمایتی یک دسته (اسکان یا وام) + «درخواست خودکار».
///
/// برای اسکان (مسکن‌ها) فیلتر استان/شهر بالای فهرست نمایش داده می‌شود و
/// شهروند هنگام درخواست، تعداد نفرات را هم مشخص می‌کند.
class SupportResourcesPage extends StatefulWidget {
  const SupportResourcesPage({super.key, required this.category});

  final SupportCategory category;

  @override
  State<SupportResourcesPage> createState() => _SupportResourcesPageState();
}

class _SupportResourcesPageState extends State<SupportResourcesPage> {
  String? _selectedProvince;
  String? _selectedCity;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    SupportStore.instance.ensureSeeded();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: widget.category.label,
        actions: [
          IconButton(
            tooltip: 'تازه‌سازی',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await SupportStore.instance.refreshResources(widget.category);
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: const Text('فهرست به‌روزرسانی شد.'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: SupportStore.instance,
        builder: (context, _) {
          final store = SupportStore.instance;
          final all = store.resources(widget.category);
          final filtered = _applyFilter(all);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: Container(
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
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          widget.category == SupportCategory.accommodation
                              ? Icons.night_shelter_rounded
                              : Icons.account_balance_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.category.label,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.category == SupportCategory.accommodation
                                  ? 'اسکان‌گاه‌های معرفی‌شده با فیلتر استان و شهر و درخواست فوری'
                                  : 'برنامه‌ها و تسهیلات حمایتی معرفی‌شده',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '${toPersianNumber(filtered.length)} مورد',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.category == SupportCategory.accommodation)
                _FilterBar(
                  resources: all,
                  selectedProvince: _selectedProvince,
                  selectedCity: _selectedCity,
                  searchController: _searchCtrl,
                  onSearchChanged: (v) => setState(() => _searchQuery = v.trim()),
                  onProvinceChanged: (value) {
                    setState(() {
                      _selectedProvince = value;
                      _selectedCity = null;
                    });
                  },
                  onCityChanged: (value) {
                    setState(() => _selectedCity = value);
                  },
                  onResetAll: () {
                    _searchCtrl.clear();
                    setState(() {
                      _selectedProvince = null;
                      _selectedCity = null;
                      _searchQuery = '';
                    });
                  },
                ),
              if (filtered.isEmpty)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.backgroundAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_searching_rounded,
                              size: 30,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedProvince == null &&
                                    _selectedCity == null &&
                                    _searchQuery.isEmpty
                                ? 'هنوز موردی ثبت نشده است.'
                                : 'برای این استان/شهر یا جستجو موردی پیدا نشد.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                          if (_selectedProvince != null ||
                              _selectedCity != null ||
                              _searchQuery.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {
                                  _selectedProvince = null;
                                  _selectedCity = null;
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(Icons.filter_alt_off_rounded,
                                  size: 18),
                              label: const Text('پاک کردن فیلترها'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () =>
                        SupportStore.instance.refreshResources(widget.category),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ResourceCard(resource: filtered[index]),
                        );
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<SupportResource> _applyFilter(List<SupportResource> all) {
    return all.where((r) {
      if (_selectedProvince != null && r.province != _selectedProvince) {
        return false;
      }
      if (_selectedCity != null && r.city != _selectedCity) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery;
        final hay =
            '${r.title} ${r.subcategory} ${r.province} ${r.city} ${r.locationLabel}';
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }
}

/// فیلتر جستجو و انتخاب استان/شهر با باتم‌شیت جستجوپذیر.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.resources,
    required this.selectedProvince,
    required this.selectedCity,
    required this.searchController,
    required this.onSearchChanged,
    required this.onProvinceChanged,
    required this.onCityChanged,
    required this.onResetAll,
  });

  final List<SupportResource> resources;
  final String? selectedProvince;
  final String? selectedCity;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onProvinceChanged;
  final ValueChanged<String?> onCityChanged;
  final VoidCallback onResetAll;

  Future<void> _openLocationSheet(
    BuildContext context, {
    required String title,
    required String allLabel,
    required List<String> items,
    required String? current,
    required ValueChanged<String?> onPicked,
  }) async {
    final searchCtrl = TextEditingController();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final q = searchCtrl.text.trim();
            final visible = q.isEmpty
                ? items
                : items.where((e) => e.contains(q)).toList();
            return Directionality(
              textDirection: TextDirection.rtl,
              child: DraggableScrollableSheet(
                initialChildSize: 0.65,
                minChildSize: 0.4,
                maxChildSize: 0.9,
                expand: false,
                builder: (_, scrollCtrl) => Padding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 12,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: searchCtrl,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          hintText: 'جستجو…',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    searchCtrl.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView(
                          controller: scrollCtrl,
                          children: [
                            ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              selected: current == null,
                              selectedTileColor: AppColors.backgroundAccent,
                              leading: Icon(
                                Icons.public_rounded,
                                color: current == null
                                    ? AppColors.primaryDark
                                    : AppColors.textMuted,
                              ),
                              title: Text(
                                allLabel,
                                style: TextStyle(
                                  fontWeight: current == null
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: current == null
                                      ? AppColors.primaryDark
                                      : AppColors.textPrimary,
                                ),
                              ),
                              trailing: current == null
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.primary,
                                    )
                                  : null,
                              onTap: () => Navigator.pop(ctx, '__ALL__'),
                            ),
                            const Divider(height: 8),
                            if (visible.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'موردی یافت نشد.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              )
                            else
                              for (final item in visible)
                                ListTile(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  selected: current == item,
                                  selectedTileColor: AppColors.backgroundAccent,
                                  title: Text(
                                    item,
                                    style: TextStyle(
                                      fontWeight: current == item
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: current == item
                                          ? AppColors.primaryDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  trailing: current == item
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                  onTap: () => Navigator.pop(ctx, item),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    if (picked == null) return;
    onPicked(picked == '__ALL__' ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final provinceSet = <String>{
      ...IranLocations.provinces,
      for (final r in resources)
        if (r.province.trim().isNotEmpty) r.province.trim(),
    };
    final provinces = provinceSet.toList()..sort();

    final citySet = <String>{
      if (selectedProvince != null) ...IranLocations.citiesOf(selectedProvince),
      for (final r in resources)
        if (selectedProvince == null || r.province.trim() == selectedProvince)
          if (r.city.trim().isNotEmpty) r.city.trim(),
    };
    final cities = citySet.toList()..sort();

    final safeProvince =
        provinces.contains(selectedProvince) ? selectedProvince : null;
    final safeCity = cities.contains(selectedCity) ? selectedCity : null;
    final hasFilter =
        safeProvince != null || safeCity != null || searchController.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: 'جستجو در نام اقامتگاه، شهر یا آدرس…',
                hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          searchController.clear();
                          onSearchChanged('');
                        },
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: AppColors.background,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _LocationPickerPill(
                    icon: Icons.map_outlined,
                    label: 'استان',
                    value: safeProvince ?? 'همه استان‌ها',
                    selected: safeProvince != null,
                    onTap: () => _openLocationSheet(
                      context,
                      title: 'انتخاب استان',
                      allLabel: 'همه استان‌ها',
                      items: provinces,
                      current: safeProvince,
                      onPicked: onProvinceChanged,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LocationPickerPill(
                    icon: Icons.location_city_outlined,
                    label: 'شهر',
                    value: safeCity ?? 'همه شهرها',
                    selected: safeCity != null,
                    onTap: () => _openLocationSheet(
                      context,
                      title: safeProvince != null
                          ? 'انتخاب شهر ($safeProvince)'
                          : 'انتخاب شهر',
                      allLabel: 'همه شهرها',
                      items: cities,
                      current: safeCity,
                      onPicked: onCityChanged,
                    ),
                  ),
                ),
                if (hasFilter) ...[
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: onResetAll,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.filter_alt_off_rounded,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPickerPill extends StatelessWidget {
  const _LocationPickerPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.backgroundAccent : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? AppColors.primaryDark : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: selected ? AppColors.primaryDark : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource});

  final SupportResource resource;

  Future<void> _openDetail(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SupportResourceDetailPage(resource: resource),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isAccommodation = resource.isAccommodation;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      onTap: () => _openDetail(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isAccommodation
                      ? Icons.night_shelter_rounded
                      : Icons.account_balance_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resource.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${resource.subcategory} · ${resource.locationLabel}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (isAccommodation)
                _Chip(
                  icon: Icons.groups_outlined,
                  label: resource.capacity != null
                      ? 'ظرفیت خالی: ${toPersianNumber(resource.capacity!)} نفر'
                      : resource.capacityLabel,
                  color: const Color(0xFF0F766E),
                ),
              if (resource.costLabel.isNotEmpty)
                _Chip(
                  icon: Icons.payments_outlined,
                  label: resource.costLabel,
                  color: const Color(0xFF2E7D4F),
                ),
              if (resource.phone.isNotEmpty)
                _Chip(
                  icon: Icons.call_outlined,
                  label: resource.phone,
                  color: AppColors.secondary,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}

class SupportResourceDetailPage extends StatefulWidget {
  const SupportResourceDetailPage({super.key, required this.resource});

  final SupportResource resource;

  @override
  State<SupportResourceDetailPage> createState() =>
      _SupportResourceDetailPageState();
}

class _SupportResourceDetailPageState extends State<SupportResourceDetailPage> {
  int _peopleCount = 1;
  bool _submitting = false;

  bool get _canRequest =>
      !_submitting &&
      (widget.resource.capacity == null ||
          _peopleCount <= widget.resource.capacity!);

  Future<void> _request(BuildContext context) async {
    if (!_canRequest) return;
    setState(() => _submitting = true);
    try {
      final ticket = await SupportStore.instance.requestSupport(
        category: widget.resource.category,
        resource: widget.resource,
        peopleCount: _peopleCount,
        formData: {
          'نفرات': toPersianNumber(_peopleCount),
          'منبع': 'درخواست خودکار از اپ',
        },
      );
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('درخواست ثبت شد'),
          content: Text(
            'درخواست اسکان برای ${toPersianNumber(_peopleCount)} نفر با کد رهگیری '
            '«${ticket.trackingCode}» ثبت شد و برای بررسی به پنل ادمین ارسال گردید. '
            'پس از تأیید ادمین به نماینده می‌رسد و با تأیید نماینده ظرفیت رزرو می‌شود. '
            'وضعیت و پاسخ‌ها را از «پیگیری‌های من» دنبال کنید.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('باشه'),
            ),
          ],
        ),
      );
      if (context.mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ثبت درخواست ناموفق بود. دوباره تلاش کنید.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resource = widget.resource;
    final isAccommodation = resource.isAccommodation;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: isAccommodation ? 'جزئیات اسکان و اقامت' : 'جزئیات تسهیلات',
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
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
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          isAccommodation
                              ? Icons.night_shelter_rounded
                              : Icons.account_balance_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resource.title,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${resource.subcategory} · ${resource.locationLabel}',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  radius: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'اطلاعات کامل',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _InfoRow(
                        icon: Icons.info_outline_rounded,
                        text: resource.description,
                      ),
                      if (resource.address.isNotEmpty)
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          text: 'آدرس: ${resource.address}',
                        ),
                      if (resource.phone.isNotEmpty)
                        _InfoRow(
                          icon: Icons.call_outlined,
                          text: 'تلفن: ${resource.phone}',
                        ),
                      if (resource.costLabel.isNotEmpty)
                        _InfoRow(
                          icon: Icons.payments_outlined,
                          text: 'هزینه: ${resource.costLabel}',
                        ),
                      _InfoRow(
                        icon: Icons.groups_outlined,
                        text: resource.capacity != null
                            ? 'ظرفیت خالی: ${toPersianNumber(resource.capacity!)} نفر'
                            : 'ظرفیت: ${resource.capacityLabel}',
                        showDivider: resource.eligibility.isNotEmpty,
                      ),
                      if (resource.eligibility.isNotEmpty)
                        _InfoRow(
                          icon: Icons.check_circle_outline_rounded,
                          text: 'شرایط استفاده: ${resource.eligibility}',
                          showDivider: false,
                        ),
                    ],
                  ),
                ),
                if (isAccommodation) ...[
                  const SizedBox(height: 14),
                  SurfaceCard(
                    padding: const EdgeInsets.all(14),
                    radius: 20,
                    child: _PeopleCountSelector(
                      count: _peopleCount,
                      max: resource.capacity,
                      onChanged: (v) => setState(() => _peopleCount = v),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _canRequest ? () => _request(context) : null,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.bolt_rounded, size: 20),
                      label: Text(
                        _submitting
                            ? 'در حال ثبت…'
                            : isAccommodation
                                ? 'ثبت درخواست اسکان'
                                : 'درخواست خودکار',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _canRequest
                        ? 'درخواست با کد رهگیری ثبت می‌شود؛ ابتدا ادمین و سپس نماینده بررسی می‌کنند.'
                        : 'ظرفیت خالی این مسکن برای ${toPersianNumber(_peopleCount)} نفر کافی نیست.',
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color:
                          _canRequest ? AppColors.textMuted : AppColors.moduleRose,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// انتخاب تعداد نفرات اسکان — از ۱ تا ظرفیت خالی.
class _PeopleCountSelector extends StatelessWidget {
  const _PeopleCountSelector({
    required this.count,
    required this.max,
    required this.onChanged,
  });

  final int count;
  final int? max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final canIncrease = max == null || count < max!;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.groups_outlined, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تعداد نفرات اسکان',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  max == null
                      ? 'برای چند نفر درخواست می‌دهید؟'
                      : 'حداکثر ${toPersianNumber(max!)} نفر ظرفیت خالی',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: count > 1 ? () => onChanged(count - 1) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: AppColors.primaryDark,
          ),
          Text(
            toPersianNumber(count),
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          IconButton(
            onPressed: canIncrease ? () => onChanged(count + 1) : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: AppColors.primaryDark,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.showDivider = true});

  final IconData icon;
  final String text;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}