import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/research_reports_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:url_launcher/url_launcher.dart';

class ResearchReportsAnalyticsPage extends StatefulWidget {
  const ResearchReportsAnalyticsPage({super.key});

  @override
  State<ResearchReportsAnalyticsPage> createState() => _ResearchReportsAnalyticsPageState();
}

class _ResearchReportsAnalyticsPageState extends State<ResearchReportsAnalyticsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _loadingAnalytics = true;
  bool _loadingReports = true;

  Map<String, dynamic>? _analyticsData;
  List<dynamic> _reportsList = [];
  int _reportsTotal = 0;
  final int _currentPage = 1;
  String? _selectedOffice;
  String? _selectedReportType;
  int? _selectedYear;
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _officesFilter = [];
  List<dynamic> _typesFilter = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAnalytics();
    _loadReports();
    _loadFilters();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFilters() async {
    final res = await ResearchReportsApi.getFilters();
    if (res != null && mounted) {
      setState(() {
        _officesFilter = (res['offices'] as List<dynamic>?) ?? [];
        _typesFilter = (res['reportTypes'] as List<dynamic>?) ?? [];
      });
    }
  }

  Future<void> _loadAnalytics() async {
    setState(() => _loadingAnalytics = true);
    final data = await ResearchReportsApi.getFrequencyAnalytics(
      year: _selectedYear,
      office: _selectedOffice,
    );
    if (!mounted) return;
    setState(() {
      _analyticsData = data;
      _loadingAnalytics = false;
    });
  }

  Future<void> _loadReports() async {
    setState(() => _loadingReports = true);
    final res = await ResearchReportsApi.getReports(
      page: _currentPage,
      query: _searchController.text.trim(),
      office: _selectedOffice,
      reportType: _selectedReportType,
      year: _selectedYear,
    );
    if (!mounted) return;
    setState(() {
      if (res != null) {
        _reportsList = (res['items'] as List<dynamic>?) ?? [];
        _reportsTotal = (res['total'] as int?) ?? 0;
      }
      _loadingReports = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0.5,
          title: const Text(
            'تحلیل آماری و فراوانی گزارش‌های مرکز پژوهش‌ها',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            tabs: const [
              Tab(icon: Icon(Icons.analytics_outlined), text: 'داشبورد فراوانی و آمار'),
              Tab(icon: Icon(Icons.library_books_outlined), text: 'پایگاه گزارش‌ها'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAnalyticsTab(),
            _buildReportsListTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    if (_loadingAnalytics) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_analyticsData == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text('خطا در دریافت داده‌های تحلیلی'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadAnalytics,
              child: const Text('تلاش مجدد'),
            ),
          ],
        ),
      );
    }

    final kpi = (_analyticsData!['kpi'] as Map<String, dynamic>?) ?? {};
    final byOffice = (_analyticsData!['byOffice'] as List<dynamic>?) ?? [];
    final byReportType = (_analyticsData!['byReportType'] as List<dynamic>?) ?? [];
    final byTimeline = (_analyticsData!['byTimeline'] as List<dynamic>?) ?? [];

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // KPI Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  title: 'کل گزارش‌ها',
                  value: PersianDigits.toPersian(kpi['totalReports'] ?? 0),
                  icon: Icons.article_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  title: 'دفاتر فعال',
                  value: PersianDigits.toPersian(kpi['activeOfficesCount'] ?? 0),
                  icon: Icons.account_balance_rounded,
                  color: AppColors.moduleSky,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  title: 'پربسامدترین دفتر',
                  value: (kpi['topOffice'] ?? '—').toString(),
                  icon: Icons.star_rounded,
                  color: AppColors.accent,
                  isSubtext: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  title: 'رویکرد محوری',
                  value: (kpi['topReportType'] ?? '—').toString(),
                  icon: Icons.insights_rounded,
                  color: AppColors.moduleViolet,
                  isSubtext: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Chart 1: Distribution by Research Office (توزیع فراوانی دفاتر پژوهشی)
          _buildSectionHeader('توزیع فراوانی بر اساس دفاتر تخصصی'),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: byOffice.map((item) {
                  final label = (item['label'] ?? 'نامشخص').toString();
                  final count = (item['count'] ?? 0) as int;
                  final pct = (item['percentage'] ?? 0).toDouble();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${PersianDigits.toPersian(count)} گزارش (${PersianDigits.toPersian(pct)}٪)',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: pct / 100.0,
                            minHeight: 8,
                            backgroundColor: AppColors.divider,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Chart 2: Distribution by Report Type (نوع گزارش)
          _buildSectionHeader('توزیع انواع گزارش‌های منتشرشده'),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: byReportType.map((item) {
                  final label = (item['label'] ?? 'نامشخص').toString();
                  final count = (item['count'] ?? 0) as int;
                  final pct = (item['percentage'] ?? 0).toDouble();
                  Color barColor = AppColors.moduleIndigo;
                  if (label.contains('نظارت')) barColor = AppColors.moduleOrange;
                  if (label.contains('تقنین')) barColor = AppColors.moduleGreen;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              '${PersianDigits.toPersian(count)} مورد (${PersianDigits.toPersian(pct)}٪)',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: pct / 100.0,
                            minHeight: 8,
                            backgroundColor: AppColors.divider,
                            valueColor: AlwaysStoppedAnimation<Color>(barColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Timeline Trends
          _buildSectionHeader('روند زمانی انتشار در ماه‌های اخیر'),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: byTimeline.isEmpty
                  ? const Text('داده‌ای برای نمایش بازه زمانی موجود نیست')
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: byTimeline.map((item) {
                        final period = (item['period'] ?? '').toString();
                        final count = (item['count'] ?? 0) as int;
                        return Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundAccent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${PersianDigits.toPersian(count)} گزارش',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              PersianDigits.toPersian(period),
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildReportsListTab() {
    return Column(
      children: [
        // Search & Filter Bar
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'جستجو در عنوان، موضوع یا شماره مسلسل گزارش...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      _loadReports();
                    },
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _loadReports(),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('همه (${PersianDigits.toPersian(_reportsTotal)})'),
                      selected: _selectedOffice == null && _selectedReportType == null,
                      onSelected: (_) {
                        setState(() {
                          _selectedOffice = null;
                          _selectedReportType = null;
                        });
                        _loadReports();
                        _loadAnalytics();
                      },
                    ),
                    const SizedBox(width: 6),
                    ..._typesFilter.map((t) {
                      final type = (t['report_type'] ?? '').toString();
                      final isSelected = _selectedReportType == type;
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          label: Text(type),
                          selected: isSelected,
                          onSelected: (val) {
                            setState(() => _selectedReportType = val ? type : null);
                            _loadReports();
                            _loadAnalytics();
                          },
                        ),
                      );
                    }),
                    const SizedBox(width: 6),
                    ..._officesFilter.map((f) {
                      final name = (f['office'] ?? '').toString();
                      final isSelected = _selectedOffice == name;
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          label: Text(name),
                          selected: isSelected,
                          onSelected: (val) {
                            setState(() => _selectedOffice = val ? name : null);
                            _loadReports();
                            _loadAnalytics();
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),

        // List View
        Expanded(
          child: _loadingReports
              ? const Center(child: CircularProgressIndicator())
              : _reportsList.isEmpty
                  ? const Center(child: Text('گزارشی با این مشخصات یافت نشد.'))
                  : RefreshIndicator(
                      onRefresh: _loadReports,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _reportsList.length,
                        itemBuilder: (context, index) {
                          final item = _reportsList[index] as Map<String, dynamic>;
                          return _buildReportItemCard(item);
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildReportItemCard(Map<String, dynamic> item) {
    final title = (item['title'] ?? 'بدون عنوان').toString();
    final office = (item['office'] ?? 'مرکز پژوهش‌ها').toString();
    final date = (item['publishedDateJalali'] ?? '—').toString();
    final type = (item['reportType'] ?? 'گزارش کارشناسی').toString();
    final pdfUrl = item['pdfUrl'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      office,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    type,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
                const Spacer(),
                Text(
                  PersianDigits.toPersian(date),
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, height: 1.45),
            ),
            if (item['summary'] != null && (item['summary'] as String).isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item['summary'].toString(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.55),
              ),
            ],
            if (pdfUrl != null && pdfUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final uri = Uri.tryParse(pdfUrl);
                      if (uri != null &&
                          await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } else if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('امکان باز کردن لینک نیست: $pdfUrl')),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('دریافت فایل PDF', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isSubtext = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: isSubtext ? 13 : 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
