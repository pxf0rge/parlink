import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/city_council/presentation/pages/create_council_suggestion_page.dart';

/// صفحه مستقل «پیشنهادهای شهر و شورای شهر» — کاملاً مجزا از پیشنهادهای مجلس.
class CouncilSuggestionsPage extends StatefulWidget {
  const CouncilSuggestionsPage({this.cityId, super.key});

  final int? cityId;

  @override
  State<CouncilSuggestionsPage> createState() => _CouncilSuggestionsPageState();
}

class _CouncilSuggestionsPageState extends State<CouncilSuggestionsPage> {
  final _repo = CityCouncilRepository();
  final _searchController = TextEditingController();

  List<CouncilSuggestionItem> _items = [];
  bool _loading = true;
  String? _error;
  String _selectedCommission = 'همه';

  static const _commissions = [
    'همه',
    'عمران و حمل‌ونقل',
    'خدمات و سلامت شهری',
    'فرهنگی و امور اجتماعی',
    'برنامه و بودجه',
    'نظارت و حقوقی',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.fetchSuggestions(
        cityId: widget.cityId,
        commission: _selectedCommission == 'همه' ? null : _selectedCommission,
        q: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری پیشنهادهای شورای شهر.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleSupport(CouncilSuggestionItem item) async {
    final nextState = !item.supportedByMe;
    final nextCount = nextState ? item.supportCount + 1 : (item.supportCount > 0 ? item.supportCount - 1 : 0);

    setState(() {
      final idx = _items.indexWhere((x) => x.id == item.id);
      if (idx != -1) {
        _items[idx] = item.copyWith(supportedByMe: nextState, supportCount: nextCount);
      }
    });

    final ok = await _repo.toggleSupportSuggestion(item.id, item.supportedByMe);
    if (!ok && mounted) {
      // بازگردانی در صورت شکست
      setState(() {
        final idx = _items.indexWhere((x) => x.id == item.id);
        if (idx != -1) {
          _items[idx] = item;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ثبت حمایت با خطا مواجه شد. لطفاً اتصال اینترنت را بررسی کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateCouncilSuggestionPage(cityId: widget.cityId),
      ),
    );
    if (created == true && mounted) {
      await _load();
    }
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
          title: 'پیشنهادهای شورای شهر',
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _load,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'پیشنهاد به شورا',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: Column(
          children: [
            // بنر راهنمای شورا
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: SurfaceCard(
                padding: const EdgeInsets.all(14),
                radius: 16,
                child: Row(
                  children: [
                    const AccentIconBox(
                      icon: ParlinkIcons.lamp,
                      color: AppColors.moduleOrange,
                      size: 40,
                      iconSize: 20,
                      showBackground: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'پیشنهادها و مطالبات مدیریت شهری',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'ایده‌های شهروندی مستقیماً به کمیسیون‌های تخصصی شورای اسلامی شهر ارجاع داده می‌شوند.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // نوار جستجو
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: TextField(
                controller: _searchController,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'جستجو در موضوع، محله یا شرح پیشنهاد...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _load();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            // نوار فیلتر کمیسیون‌های شورا
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: _commissions.map((c) {
                  final selected = _selectedCommission == c;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedCommission = c);
                        _load();
                      },
                      selectedColor: AppColors.primaryDark,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(
                          color: selected ? AppColors.primaryDark : AppColors.border,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            // فهرست کارت‌ها
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!),
                              const SizedBox(height: 10),
                              FilledButton.tonal(
                                onPressed: _load,
                                child: const Text('تلاش مجدد'),
                              ),
                            ],
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.lightbulb_outline_rounded,
                                      size: 48,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'پیشنهادی برای این کمیسیون ثبت نشده است.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.icon(
                                      onPressed: _openCreate,
                                      icon: const Icon(Icons.add, size: 18),
                                      label: const Text('اولین پیشنهاد را شما ثبت کنید'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              color: AppColors.primary,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
                                itemCount: _items.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  return _CouncilSuggestionCard(
                                    item: item,
                                    onSupport: () => _toggleSupport(item),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CouncilSuggestionCard extends StatelessWidget {
  const _CouncilSuggestionCard({
    required this.item,
    required this.onSupport,
  });

  final CouncilSuggestionItem item;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // تگ کمیسیون و منطقه
            Row(
              children: [
                if (item.commissionTitle.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.commissionTitle,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (item.district.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF2F3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.district,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: item.status == 'approved'
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.status == 'approved' ? 'پذیرفته‌شده شورا' : 'در صف بررسی شورا',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: item.status == 'approved'
                          ? const Color(0xFF166534)
                          : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'ثبت‌شده توسط: ${item.authorName}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                // دکمه حمایت
                InkWell(
                  onTap: onSupport,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: item.supportedByMe
                          ? AppColors.moduleOrange.withValues(alpha: 0.15)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: item.supportedByMe
                            ? AppColors.moduleOrange
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.supportedByMe
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: item.supportedByMe
                              ? AppColors.moduleOrange
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          item.supportedByMe ? 'حمایت کردید' : 'حمایت می‌کنم',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: item.supportedByMe
                                ? AppColors.moduleOrange
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (item.supportCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            toPersianNumber(item.supportCount),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.moduleOrange,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
