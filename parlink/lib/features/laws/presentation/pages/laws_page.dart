import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/laws/data/laws_repository.dart';
import 'package:parlink/features/laws/domain/models/law.dart';
import 'package:parlink/features/laws/presentation/pages/law_ai_page.dart';
import 'package:parlink/features/laws/presentation/pages/law_details_page.dart';

/// فهرست قوانین — هر صفحه ۲۰ مورد با کنترل صفحهٔ قبلی/بعدی.
class LawsPage extends StatefulWidget {
  const LawsPage({super.key});

  static const int pageSize = 20;

  @override
  State<LawsPage> createState() => _LawsPageState();
}

class _LawsPageState extends State<LawsPage> {
  final _repo = LawsRepository();
  final _searchController = TextEditingController();

  List<LawSummary> _items = [];
  int _page = 1;
  int _total = 0;
  int _totalPages = 1;
  bool _loading = true;
  String? _error;
  String _activeQuery = '';

  @override
  void initState() {
    super.initState();
    _load(page: 1);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({required int page}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _repo.fetchLaws(
        page: page,
        query: _searchController.text,
      );
      if (!mounted) return;
      final totalPages = result.total == 0
          ? 1
          : ((result.total + LawsPage.pageSize - 1) ~/ LawsPage.pageSize);
      setState(() {
        _activeQuery = _searchController.text.trim();
        _items = result.items;
        _total = result.total;
        _page = result.page;
        _totalPages = totalPages;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED') return;
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری قوانین ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _goTo(int page) {
    if (page < 1 || page > _totalPages || page == _page || _loading) return;
    _load(page: page);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'قوانین مصوب',
        actions: [
          IconButton(
            tooltip: 'دستیار هوشمند قوانین',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LawAiPage()),
            ),
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // کارت معرفی آرام و راهنمای جستجو
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _CalmIntroBanner(
              onAiTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LawAiPage()),
              ),
            ),
          ),
          // فیلد جستجوی ساده و خلوت
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              radius: 14,
              showShadow: false,
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(page: 1),
                      decoration: const InputDecoration(
                        hintText: 'جستجوی عنوان یا موضوع قانون…',
                        hintStyle: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                      onPressed: () {
                        _searchController.clear();
                        _load(page: 1);
                      },
                    ),
                  IconButton(
                    tooltip: 'جستجو',
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.primary),
                    onPressed: () => _load(page: 1),
                  ),
                ],
              ),
            ),
          ),
          if (!_loading && _error == null && _total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Row(
                children: [
                  Text(
                    _activeQuery.isEmpty
                        ? 'فهرست مصوبات مجلس شورای اسلامی'
                        : 'نتایج جستجو برای «$_activeQuery»',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    'صفحه ${toPersianNumber(_page)} از ${toPersianNumber(_totalPages)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ),
            ),
          Expanded(child: _body()),
          if (!_loading && _error == null && _total > 0)
            _PaginationBar(
              page: _page,
              totalPages: _totalPages,
              onPrev: () => _goTo(_page - 1),
              onNext: () => _goTo(_page + 1),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(strokeWidth: 2.5),
            const SizedBox(height: 14),
            Text(
              'در حال آماده‌سازی فهرست قوانین…',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      );
    }
    if (_error != null && _items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _load(page: _page),
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _activeQuery.isEmpty
                ? 'هنوز قانونی در سامانه ذخیره نشده است.'
                : 'نتیجه‌ای برای این جستجو پیدا نشد.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(page: _page),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final law = _items[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LawCard(
              law: law,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LawDetailsPage(lawId: law.id),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _CalmIntroBanner extends StatelessWidget {
  const _CalmIntroBanner({required this.onAiTap});

  final VoidCallback onAiTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.glassFill.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Color(0xFF0F766E),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'قوانین و مصوبات به زبان ساده',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'متن و سرفصل مصوبات را مطالعه کنید یا از هوش مصنوعی بپرسید.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onAiTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF0F766E).withValues(alpha: 0.2)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFF0F766E)),
                  SizedBox(width: 4),
                  Text(
                    'هوش مصنوعی',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F766E),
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

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.page,
    required this.totalPages,
    required this.onPrev,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
        decoration: BoxDecoration(
          color: AppColors.glassFill.withValues(alpha: 0.92),
          border: const Border(top: BorderSide(color: AppColors.glassBorder)),
        ),
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: page > 1 ? onPrev : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('صفحه قبلی', style: TextStyle(fontSize: 12.5)),
            ),
            Expanded(
              child: Text(
                'صفحه ${toPersianNumber(page)} از ${toPersianNumber(totalPages)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: page < totalPages ? onNext : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text('صفحه بعدی', style: TextStyle(fontSize: 12.5)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LawCard extends StatelessWidget {
  const _LawCard({required this.law, required this.onTap});

  final LawSummary law;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final snippet = (law.summary != null && law.summary!.isNotEmpty)
        ? law.summary!
        : (law.subject ?? '');

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 14,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.moduleIndigo.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  ParlinkIcons.book,
                  color: AppColors.moduleIndigo,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  law.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
          if (snippet.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 42),
              child: Text(
                snippet,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 42),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (law.isRewritten)
                  _SoftBadge(
                    icon: Icons.auto_awesome_rounded,
                    label: 'روان',
                    color: const Color(0xFF059669),
                  ),
                if (law.approvalDateJalali != null)
                  _SoftBadge(
                    icon: Icons.event_outlined,
                    label: toPersianDigits(law.approvalDateJalali!),
                    color: AppColors.textSecondary,
                  ),
                if (law.status != null)
                  _SoftBadge(
                    icon: Icons.check_circle_outline_rounded,
                    label: law.status!,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

