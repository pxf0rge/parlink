import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/ai_assistant_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';

class AiAssistantHubPage extends StatefulWidget {
  const AiAssistantHubPage({super.key});

  @override
  State<AiAssistantHubPage> createState() => _AiAssistantHubPageState();
}

class _AiAssistantHubPageState extends State<AiAssistantHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Tab 1 state: AI Reports
  bool _loadingReports = true;
  bool _generatingReport = false;
  String _selectedPeriod = 'last_30_days';
  Map<String, dynamic>? _currentReport;
  List<Map<String, dynamic>> _reportsArchive = [];

  // Tab 2 state: Specialized News & Topics
  bool _loadingNews = true;
  bool _loadingDigest = false;
  List<Map<String, dynamic>> _newsList = [];
  Map<String, dynamic>? _newsPreferences;
  Map<String, dynamic>? _executiveDigest;
  String _selectedDomain = 'all';
  bool _onlyPinned = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadReports();
    _loadNews();
    _loadPreferences();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Tab 1: AI Performance Reports
  // ---------------------------------------------------------------------------

  Future<void> _loadReports() async {
    setState(() => _loadingReports = true);
    final list = await AiAssistantApi.getAiReports(repId: 1, limit: 15);
    if (!mounted) return;

    if (list.isNotEmpty) {
      _currentReport = list.first;
      _reportsArchive = list;
    } else {
      // اگر گزارشی وجود نداشت، اولین گزارش را خودکار تولید کن
      _handleGenerateReport(silent: true);
    }
    setState(() => _loadingReports = false);
  }

  Future<void> _handleGenerateReport({bool silent = false}) async {
    if (!silent) {
      setState(() => _generatingReport = true);
    }
    final report = await AiAssistantApi.generateAiReport(
      repId: 1,
      periodType: _selectedPeriod,
    );
    if (!mounted) return;

    setState(() {
      _generatingReport = false;
      if (report != null) {
        _currentReport = report;
        _reportsArchive.insert(0, report);
      }
    });

    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(report != null
              ? 'گزارش ارزیابی هوش مصنوعی با موفقیت تولید شد.'
              : 'خطا در برقراری ارتباط با سرویس هوش مصنوعی.'),
          backgroundColor: report != null ? AppColors.accent : Colors.red.shade700,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Specialized News & Topics
  // ---------------------------------------------------------------------------

  Future<void> _loadPreferences() async {
    final prefs = await AiAssistantApi.getNewsPreferences(repId: 1);
    if (mounted && prefs != null) {
      setState(() => _newsPreferences = prefs);
    }
  }

  Future<void> _loadNews() async {
    setState(() => _loadingNews = true);
    final news = await AiAssistantApi.getSpecializedNews(
      repId: 1,
      domain: _selectedDomain,
      search: _searchQuery.isEmpty ? null : _searchQuery,
      onlyPinned: _onlyPinned,
    );
    if (!mounted) return;
    setState(() {
      _newsList = news;
      _loadingNews = false;
    });
  }

  Future<void> _togglePin(int newsId, int index) async {
    final newPinnedState = await AiAssistantApi.togglePinNews(repId: 1, newsId: newsId);
    if (!mounted || newPinnedState == null) return;

    setState(() {
      _newsList[index]['is_pinned'] = newPinnedState;
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(newPinnedState
            ? 'موضوع با موفقیت به اهم موضوعات نطق سنجاق شد 📌'
            : 'موضوع از فهرست سنجاق‌شده‌ها برداشته شد.'),
        backgroundColor: newPinnedState ? AppColors.primary : Colors.grey.shade700,
      ),
    );
  }

  Future<void> _generateExecutiveDigest() async {
    setState(() => _loadingDigest = true);
    final digest = await AiAssistantApi.getExecutiveDigest(repId: 1);
    if (!mounted) return;
    setState(() {
      _executiveDigest = digest;
      _loadingDigest = false;
    });
  }

  // ---------------------------------------------------------------------------
  // Build Methods
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'دستیار هوش مصنوعی و رصد اخبار',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0.5,
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: const [
              Tab(
                icon: Icon(Icons.analytics_rounded, size: 20),
                text: 'گزارش دوره‌ای عملکرد',
              ),
              Tab(
                icon: Icon(Icons.newspaper_rounded, size: 20),
                text: 'رصد اخبار و اهم موضوعات',
              ),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAiReportTab(),
            _buildNewsTab(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1 View: AI Periodic Reports
  // ---------------------------------------------------------------------------

  Widget _buildAiReportTab() {
    if (_loadingReports) {
      return const Center(child: CircularProgressIndicator());
    }

    final kpi = _currentReport?['kpi_metrics'] as Map? ?? {};
    final actCount = (kpi['activities']?['count'] ?? 0) as int;
    final casesTotal = (kpi['citizen_cases']?['total'] ?? 0) as int;
    final casesResolved = (kpi['citizen_cases']?['resolved'] ?? 0) as int;
    final resRate = (kpi['citizen_cases']?['resolution_rate'] ?? 100).toString();
    final meetingsCount = (kpi['meetings']?['count'] ?? 0) as int;
    final fbAvg = (kpi['period_feedback']?['avg_rating'] ?? 0.0).toString();
    final fbCount = (kpi['period_feedback']?['count'] ?? 0) as int;

    final summary = _currentReport?['ai_summary'] as String? ?? 'گزارشی یافت نشد.';
    final strengths = (_currentReport?['strengths'] as List?) ?? [];
    final improvements = (_currentReport?['improvement_areas'] as List?) ?? [];
    final recommendations = (_currentReport?['actionable_recommendations'] as List?) ?? [];

    return RefreshIndicator(
      onRefresh: _loadReports,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Assistant Header Banner
          _buildAssistantHeroBanner(),
          const SizedBox(height: 14),

          // Period Selector Chips
          _buildPeriodSelector(),
          const SizedBox(height: 16),

          // Current Report KPI Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'نطق‌ها و فعالیت‌ها',
                  PersianDigits.toPersian(actCount),
                  Icons.campaign_outlined,
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  'حل مطالبات',
                  '${PersianDigits.toPersian(casesResolved)} از ${PersianDigits.toPersian(casesTotal)}',
                  Icons.task_alt_rounded,
                  Colors.green.shade700,
                  sublabel: 'نرخ تحقق: ${PersianDigits.toPersian(resRate)}٪',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'جلسات مردمی',
                  PersianDigits.toPersian(meetingsCount),
                  Icons.groups_rounded,
                  Colors.orange.shade700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  'رضایت شهروندان',
                  '★ ${PersianDigits.toPersian(fbAvg)}',
                  Icons.star_rounded,
                  Colors.amber.shade700,
                  sublabel: '${PersianDigits.toPersian(fbCount)} ارزیابی ثبت‌شده',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // AI Executive Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withAlpha(20),
                  Colors.purple.withAlpha(15),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withAlpha(80)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'ارزیابی و جمع‌بندی هوش مصنوعی',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  summary,
                  style: const TextStyle(fontSize: 13, height: 1.7, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Strengths
          if (strengths.isNotEmpty) ...[
            _buildSectionHeader('نقاط قوت برجسته در دوره:', Icons.check_circle, Colors.green),
            const SizedBox(height: 8),
            ...strengths.map((s) => _buildBulletItem(s.toString(), Colors.green)),
            const SizedBox(height: 14),
          ],

          // Improvement Areas
          if (improvements.isNotEmpty) ...[
            _buildSectionHeader('زمینه‌های نیازمند پیگیری و توجه بیشتر:', Icons.warning_amber_rounded, Colors.amber.shade800),
            const SizedBox(height: 8),
            ...improvements.map((s) => _buildBulletItem(s.toString(), Colors.amber.shade800)),
            const SizedBox(height: 14),
          ],

          // Recommendations
          if (recommendations.isNotEmpty) ...[
            _buildSectionHeader('پیشنهادهای راهبردی و محورهای نطق پارلمانی:', Icons.lightbulb_outline, Colors.purple),
            const SizedBox(height: 8),
            ...recommendations.map((s) => _buildBulletItem(s.toString(), Colors.purple)),
            const SizedBox(height: 20),
          ],

          // Historical Archive Drawer / Tile
          if (_reportsArchive.length > 1) ...[
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'آرشیو گزارش‌های دوره‌های قبل',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  '${PersianDigits.toPersian(_reportsArchive.length)} دوره',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._reportsArchive.skip(1).take(5).map((rep) {
              final date = rep['created_at']?.toString().split(' ').first ?? '';
              final pType = rep['period_type'] ?? '';
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: AppColors.textSecondary, size: 20),
                title: Text(
                  'گزارش دوره $pType (${PersianDigits.toPersian(date)})',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_left, size: 18),
                onTap: () {
                  setState(() => _currentReport = rep);
                },
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildAssistantHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.psychology, color: AppColors.primary, size: 26),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'دستیار هوشمند تحلیل عملکرد پارلمانی',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 2),
                Text(
                  'ارزیابی خودکار مستندات، پرونده‌های مردمی و جلسات حوزه انتخابیه',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('۳۰ روز اخیر', style: TextStyle(fontSize: 11.5)),
                selected: _selectedPeriod == 'last_30_days',
                selectedColor: AppColors.primary.withAlpha(35),
                onSelected: (_) {
                  setState(() => _selectedPeriod = 'last_30_days');
                },
              ),
              ChoiceChip(
                label: const Text('ماه جاری', style: TextStyle(fontSize: 11.5)),
                selected: _selectedPeriod == 'current_month',
                selectedColor: AppColors.primary.withAlpha(35),
                onSelected: (_) {
                  setState(() => _selectedPeriod = 'current_month');
                },
              ),
              ChoiceChip(
                label: const Text('فصل اخیر (۹۰ روز)', style: TextStyle(fontSize: 11.5)),
                selected: _selectedPeriod == 'last_90_days',
                selectedColor: AppColors.primary.withAlpha(35),
                onSelected: (_) {
                  setState(() => _selectedPeriod = 'last_90_days');
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: _generatingReport
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.auto_awesome, size: 16),
              label: const Text(
                'تولید گزارش تحلیلی جدید',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: _generatingReport ? null : () => _handleGenerateReport(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String title, String value, IconData icon, Color color, {String? sublabel}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color),
          ),
          if (sublabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                sublabel,
                style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildBulletItem(String text, Color bulletColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: CircleAvatar(radius: 3, backgroundColor: bulletColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, height: 1.6, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2 View: News & Topics
  // ---------------------------------------------------------------------------

  Widget _buildNewsTab() {
    return RefreshIndicator(
      onRefresh: () async {
        await _loadPreferences();
        await _loadNews();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Preferences bar
          _buildPreferencesCard(),
          const SizedBox(height: 12),

          // Executive Speech Digest Card
          _buildExecutiveDigestCard(),
          const SizedBox(height: 14),

          // Search Bar
          _buildNewsSearchBar(),
          const SizedBox(height: 10),

          // Domain Filter Chips
          _buildDomainFilters(),
          const SizedBox(height: 14),

          // News List Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'اخبار و گزاره‌های تخصصی (${PersianDigits.toPersian(_newsList.length)} خبر)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(
                _onlyPinned ? '📌 فقط سنجاق‌شده‌ها' : 'همه اخبار رصدشده',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_loadingNews)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_newsList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'خبری در این دسته‌بندی یافت نشد.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ..._newsList.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return _buildNewsCard(item, index);
            }),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard() {
    final commission = _newsPreferences?['commission'] ?? 'کمیسیون تخصصی';
    final keywords = (_newsPreferences?['keywords'] as List?) ?? [];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'حوزه تخصصی: $commission',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _openEditPreferencesDialog,
                child: const Text(
                  'ویرایش کلیدواژه‌ها',
                  style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          if (keywords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: keywords.map((k) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '# $k',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExecutiveDigestCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.amber.withAlpha(25),
            Colors.orange.withAlpha(20),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.withAlpha(90)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _executiveDigest != null,
          leading: const Icon(Icons.record_voice_over, color: Colors.amber, size: 22),
          title: const Text(
            'گزیده راهبردی هوش مصنوعی برای نطق مجلس (Digest)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          subtitle: const Text(
            'استخراج هوشمند محورهای سخنرانی و تذکر از اهم موضوعات سنجاق‌شده',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_executiveDigest == null) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: _loadingDigest
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.auto_awesome, size: 16),
                      label: const Text('استخراج محورهای سخنرانی ✨', style: TextStyle(fontSize: 12)),
                      onPressed: _loadingDigest ? null : _generateExecutiveDigest,
                    ),
                  ] else ...[
                    // Digest Content
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _executiveDigest?['executive_headline'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                          ),
                          const SizedBox(height: 8),
                          const Text('محورهای کلیدی نطق (Talking Points):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          const SizedBox(height: 4),
                          ...((_executiveDigest?['talking_points'] as List?) ?? []).map((tp) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $tp', style: const TextStyle(fontSize: 11, height: 1.5)),
                              )),
                          const SizedBox(height: 8),
                          const Text('اقدامات نظارتی/تقنینی پیشنهادی:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.purple)),
                          const SizedBox(height: 4),
                          ...((_executiveDigest?['legislative_recommendations'] as List?) ?? []).map((lr) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $lr', style: const TextStyle(fontSize: 11, height: 1.5)),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('به‌روزرسانی گزاره‌ها', style: TextStyle(fontSize: 11)),
                        onPressed: _loadingDigest ? null : _generateExecutiveDigest,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        onChanged: (val) {
          _searchQuery = val;
          _loadNews();
        },
        decoration: const InputDecoration(
          hintText: 'جستجوی کلیدواژه در اخبار روز...',
          hintStyle: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }

  Widget _buildDomainFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('همه اخبار', style: TextStyle(fontSize: 11)),
            selected: _selectedDomain == 'all' && !_onlyPinned,
            selectedColor: AppColors.primary.withAlpha(35),
            onSelected: (_) {
              setState(() {
                _selectedDomain = 'all';
                _onlyPinned = false;
              });
              _loadNews();
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('📌 فقط سنجاق‌شده‌ها', style: TextStyle(fontSize: 11)),
            selected: _onlyPinned,
            selectedColor: Colors.amber.withAlpha(60),
            onSelected: (val) {
              setState(() => _onlyPinned = val);
              _loadNews();
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('اقتصادی و مسکن', style: TextStyle(fontSize: 11)),
            selected: _selectedDomain == 'economy',
            selectedColor: AppColors.primary.withAlpha(35),
            onSelected: (_) {
              setState(() {
                _selectedDomain = 'economy';
                _onlyPinned = false;
              });
              _loadNews();
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('عمران و زیرساخت', style: TextStyle(fontSize: 11)),
            selected: _selectedDomain == 'infrastructure',
            selectedColor: AppColors.primary.withAlpha(35),
            onSelected: (_) {
              setState(() {
                _selectedDomain = 'infrastructure';
                _onlyPinned = false;
              });
              _loadNews();
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('انرژی و آب', style: TextStyle(fontSize: 11)),
            selected: _selectedDomain == 'energy',
            selectedColor: AppColors.primary.withAlpha(35),
            onSelected: (_) {
              setState(() {
                _selectedDomain = 'energy';
                _onlyPinned = false;
              });
              _loadNews();
            },
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('بهداشت و درمان', style: TextStyle(fontSize: 11)),
            selected: _selectedDomain == 'health',
            selectedColor: AppColors.primary.withAlpha(35),
            onSelected: (_) {
              setState(() {
                _selectedDomain = 'health';
                _onlyPinned = false;
              });
              _loadNews();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCard(Map<String, dynamic> item, int index) {
    final newsId = (item['id'] ?? 0) as int;
    final title = item['title'] ?? '';
    final summary = item['summary'] ?? '';
    final source = item['source_name'] ?? 'خبرگزاری';
    final isPinned = item['is_pinned'] == true;
    final bullets = (item['ai_bullet_points'] as List?) ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPinned ? Colors.amber.shade700 : AppColors.border,
          width: isPinned ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  source,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: Icon(
                  isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: isPinned ? Colors.amber.shade800 : AppColors.textSecondary,
                  size: 20,
                ),
                tooltip: isPinned ? 'برداشتن سنجاق' : 'سنجاق به اهم موضوعات',
                onPressed: () => _togglePin(newsId, index),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 6),
          Text(
            summary,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.6),
          ),
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 12, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text('نکات کلیدی هوش مصنوعی:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...bullets.map((b) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text('• $b', style: const TextStyle(fontSize: 10.5, height: 1.4)),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openEditPreferencesDialog() {
    final currentKeywords = ((_newsPreferences?['keywords'] as List?) ?? ['مسکن', 'اشتغال']).cast<String>().toList();
    final kwController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('تنظیم کلیدواژه‌های تخصصی', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('کلیدواژه‌های مورد نظر برای پایش روزانه اخبار:', style: TextStyle(fontSize: 11)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: kwController,
                          decoration: const InputDecoration(
                            hintText: 'افزودن کلیدواژه جدید...',
                            hintStyle: TextStyle(fontSize: 11),
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: AppColors.primary),
                        onPressed: () {
                          final text = kwController.text.trim();
                          if (text.isNotEmpty && !currentKeywords.contains(text)) {
                            setDialogState(() {
                              currentKeywords.add(text);
                            });
                            kwController.clear();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: currentKeywords.map((k) {
                      return Chip(
                        label: Text(k, style: const TextStyle(fontSize: 10)),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () {
                          setDialogState(() {
                            currentKeywords.remove(k);
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await AiAssistantApi.saveNewsPreferences(
                    repId: 1,
                    commission: _newsPreferences?['commission'],
                    keywords: currentKeywords,
                  );
                  if (mounted) {
                    _loadPreferences();
                    _loadNews();
                  }
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
