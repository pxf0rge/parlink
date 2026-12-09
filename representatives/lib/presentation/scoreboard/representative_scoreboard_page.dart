import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/rep_scoreboard_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/presentation/scoreboard/rep_feedback_dialog.dart';

class RepresentativeScoreboardPage extends StatefulWidget {
  const RepresentativeScoreboardPage({super.key});

  @override
  State<RepresentativeScoreboardPage> createState() => _RepresentativeScoreboardPageState();
}

class _RepresentativeScoreboardPageState extends State<RepresentativeScoreboardPage> {
  bool _loading = true;
  bool _recalculating = false;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _filteredItems = [];
  String _searchQuery = '';
  String _selectedFilter = 'all'; // 'all', 'badged', 'top'

  @override
  void initState() {
    super.initState();
    _loadScoreboard();
  }

  Future<void> _loadScoreboard() async {
    setState(() => _loading = true);
    final res = await RepScoreboardApi.getScoreboard(page: 1, perPage: 100);
    if (!mounted) return;

    if (res != null && res['items'] is List) {
      _items = (res['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _applyFilter();
    }
    setState(() => _loading = false);
  }

  void _applyFilter() {
    setState(() {
      _filteredItems = _items.where((rep) {
        final name = (rep['full_name'] ?? '').toString().toLowerCase();
        final district = (rep['constituency'] ?? rep['district'] ?? '').toString().toLowerCase();
        final q = _searchQuery.trim().toLowerCase();
        final matchesSearch = q.isEmpty || name.contains(q) || district.contains(q);

        if (!matchesSearch) return false;

        if (_selectedFilter == 'badged') {
          final badges = rep['badges'] as List? ?? [];
          return badges.isNotEmpty;
        } else if (_selectedFilter == 'top') {
          final score = (rep['total_score'] is num) ? (rep['total_score'] as num).toDouble() : 0.0;
          return score >= 60.0;
        }
        return true;
      }).toList();
    });
  }

  Future<void> _handleRecalculate() async {
    setState(() => _recalculating = true);
    final ok = await RepScoreboardApi.recalculateScoreboard();
    if (!mounted) return;
    setState(() => _recalculating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'امتیازات و مدال‌های تمام نمایندگان با موفقیت بازسنجی شد.'
            : 'خطا در بازسنجی امتیازات.'),
        backgroundColor: ok ? AppColors.accent : Colors.red.shade700,
      ),
    );

    if (ok) {
      _loadScoreboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'تابلوی امتیازات و مدال‌های نمایندگان',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0.5,
          actions: [
            IconButton(
              icon: _recalculating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              tooltip: 'محاسبه مجدد امتیازات',
              onPressed: _recalculating ? null : _handleRecalculate,
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'فرمول ارزیابی',
              onPressed: _showFormulaInfo,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadScoreboard,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  children: [
                    // Podium Top 3 (if at least 3 reps exist)
                    if (_items.length >= 3 && _searchQuery.isEmpty && _selectedFilter == 'all')
                      _buildPodiumView(),

                    // Search & Filter Bar
                    _buildSearchBar(),
                    const SizedBox(height: 10),
                    _buildFilterChips(),
                    const SizedBox(height: 14),

                    // Results List Header
                    Row(
                      children: [
                        const Icon(Icons.leaderboard, size: 20, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(
                          'رده‌بندی عملکرد (${PersianDigits.toPersian(_filteredItems.length)} نماینده)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (_filteredItems.isEmpty)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 20),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.emoji_events_outlined,
                              size: 44,
                              color: AppColors.primary.withValues(alpha: 0.6),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'نماینده‌ای با این مشخصات یافت نشد.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'با ثبت فعالیت‌ها و پاسخ‌گویی به شهروندان، امتیاز و مدال‌ها در اینجا رده‌بندی می‌شوند.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._filteredItems.asMap().entries.map((entry) {
                        final index = entry.key;
                        final rep = entry.value;
                        final rank = rep['rank'] ?? (index + 1);
                        return _buildRepScoreCard(rep, rank);
                      }),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPodiumView() {
    if (_items.length < 3) return const SizedBox.shrink();
    final first = _items[0];
    final second = _items[1];
    final third = _items[2];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withAlpha(20),
            Colors.amber.withAlpha(25),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withAlpha(80)),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events, color: Colors.amber, size: 22),
              SizedBox(width: 8),
              Text(
                'برترین‌های ماه پارلینک',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd Place (Silver)
              Expanded(child: _buildPodiumColumn(second, 2, const Color(0xFFB0BEC5), 110)),
              // 1st Place (Gold)
              Expanded(child: _buildPodiumColumn(first, 1, const Color(0xFFFFB300), 135)),
              // 3rd Place (Bronze)
              Expanded(child: _buildPodiumColumn(third, 3, const Color(0xFFCD7F32), 95)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn(Map<String, dynamic> rep, int rank, Color color, double height) {
    final name = rep['full_name'] ?? 'نماینده';
    final score = (rep['total_score'] is num) ? (rep['total_score'] as num).toDouble() : 0.0;
    final badges = rep['badges'] as List? ?? [];

    return GestureDetector(
      onTap: () => _openDetailsSheet(rep),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.topCenter,
            children: [
              CircleAvatar(
                radius: rank == 1 ? 26 : 22,
                backgroundColor: color.withAlpha(50),
                child: Text(
                  name.isNotEmpty ? name.substring(0, 1) : '؟',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: color.withAlpha(120), blurRadius: 4),
                    ],
                  ),
                  child: Text(
                    rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          Text(
            '${PersianDigits.toPersian(score.toStringAsFixed(1))} امتیاز',
            style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
          ),
          if (badges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${PersianDigits.toPersian(badges.length)} نشان',
                style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            height: height * 0.45,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: color.withAlpha(60),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: color.withAlpha(140)),
            ),
            child: Center(
              child: Text(
                PersianDigits.toPersian(rank),
                style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        onChanged: (val) {
          _searchQuery = val;
          _applyFilter();
        },
        decoration: const InputDecoration(
          hintText: 'جستجوی نام نماینده یا حوزه انتخابیه...',
          hintStyle: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          prefixIcon: Icon(Icons.search, color: AppColors.textSecondary, size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('همه نمایندگان', style: TextStyle(fontSize: 12)),
            selected: _selectedFilter == 'all',
            selectedColor: AppColors.primary.withAlpha(40),
            onSelected: (_) {
              setState(() => _selectedFilter = 'all');
              _applyFilter();
            },
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('دارای نشان افتخار 🏅', style: TextStyle(fontSize: 12)),
            selected: _selectedFilter == 'badged',
            selectedColor: AppColors.primary.withAlpha(40),
            onSelected: (_) {
              setState(() => _selectedFilter = 'badged');
              _applyFilter();
            },
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('امتیاز بالای ۶۰ ⭐', style: TextStyle(fontSize: 12)),
            selected: _selectedFilter == 'top',
            selectedColor: AppColors.primary.withAlpha(40),
            onSelected: (_) {
              setState(() => _selectedFilter = 'top');
              _applyFilter();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRepScoreCard(Map<String, dynamic> rep, dynamic rank) {
    final name = rep['full_name'] ?? 'نماینده مجلس';
    final district = rep['constituency'] ?? rep['district'] ?? 'حوزه انتخابیه';
    final score = (rep['total_score'] is num) ? (rep['total_score'] as num).toDouble() : 0.0;
    final ratingAvg = (rep['avg_rating'] is num) ? (rep['avg_rating'] as num).toDouble() : 0.0;
    final ratingCount = (rep['feedback_count'] is num) ? (rep['feedback_count'] as num).toInt() : 0;
    final badges = rep['badges'] as List? ?? [];

    Color rankColor = AppColors.textSecondary;
    if (rank == 1) {
      rankColor = const Color(0xFFFFB300);
    } else if (rank == 2) {
      rankColor = const Color(0xFF78909C);
    } else if (rank == 3) {
      rankColor = const Color(0xFFCD7F32);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: rank <= 3 ? rankColor.withAlpha(120) : AppColors.border,
          width: rank <= 3 ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openDetailsSheet(rep),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Rank Indicator
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: rank <= 3 ? rankColor.withAlpha(35) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(color: rankColor.withAlpha(100)),
                      ),
                      child: Center(
                        child: Text(
                          rank <= 3
                              ? (rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉'))
                              : PersianDigits.toPersian(rank),
                          style: TextStyle(
                            fontSize: rank <= 3 ? 14 : 12,
                            fontWeight: FontWeight.bold,
                            color: rankColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Avatar
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary.withAlpha(30),
                      child: Text(
                        name.isNotEmpty ? name.substring(0, 1) : '؟',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Name & District
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            district,
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),

                    // Composite Score Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getScoreColor(score).withAlpha(30),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _getScoreColor(score).withAlpha(100)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            PersianDigits.toPersian(score.toStringAsFixed(1)),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _getScoreColor(score),
                            ),
                          ),
                          const Text(
                            'امتیاز کل',
                            style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 8),

                // Star rating & Badges row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Rating stars
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          PersianDigits.toPersian(ratingAvg.toStringAsFixed(1)),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${PersianDigits.toPersian(ratingCount)} نظر)',
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                        ),
                      ],
                    ),

                    // Badges count / icons
                    if (badges.isNotEmpty)
                      Wrap(
                        spacing: 4,
                        children: badges.take(3).map((b) {
                          final title = (b['title'] ?? b['name'] ?? '').toString();
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.amber.withAlpha(90)),
                            ),
                            child: Text(
                              title,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          );
                        }).toList(),
                      )
                    else
                      const Text(
                        'بدون نشان',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 70) return const Color(0xFF2E7D32); // Deep Green
    if (score >= 50) return const Color(0xFF1976D2); // Blue
    if (score >= 35) return const Color(0xFFF57C00); // Orange
    return const Color(0xFFD32F2F); // Red
  }

  void _openDetailsSheet(Map<String, dynamic> rep) {
    final repId = (rep['representative_id'] ?? rep['id'] ?? 0) as int;
    final name = rep['full_name'] ?? 'نماینده';
    final district = rep['constituency'] ?? rep['district'] ?? '';
    final score = (rep['total_score'] is num) ? (rep['total_score'] as num).toDouble() : 0.0;
    final ratingAvg = (rep['avg_rating'] is num) ? (rep['avg_rating'] as num).toDouble() : 0.0;
    final ratingCount = (rep['feedback_count'] is num) ? (rep['feedback_count'] as num).toInt() : 0;
    final badges = rep['badges'] as List? ?? [];

    final sFeedback = (rep['s_feedback'] is num) ? (rep['s_feedback'] as num).toDouble() : 0.0;
    final sResponse = (rep['s_response'] is num) ? (rep['s_response'] as num).toDouble() : 0.0;
    final sActivity = (rep['s_activity'] is num) ? (rep['s_activity'] as num).toDouble() : 0.0;
    final sPresence = (rep['s_presence'] is num) ? (rep['s_presence'] as num).toDouble() : 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            height: MediaQuery.of(ctx).size.height * 0.8,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Sheet Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary.withAlpha(30),
                        child: Text(
                          name.isNotEmpty ? name.substring(0, 1) : '؟',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            Text(
                              district,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.star_rounded, color: Colors.amber, size: 15),
                                const SizedBox(width: 3),
                                Text(
                                  '${PersianDigits.toPersian(ratingAvg.toStringAsFixed(1))} (${PersianDigits.toPersian(ratingCount)} نظر)',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getScoreColor(score).withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _getScoreColor(score).withAlpha(120)),
                        ),
                        child: Text(
                          '${PersianDigits.toPersian(score.toStringAsFixed(1))} / ۱۰۰',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _getScoreColor(score),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Body Breakdown & Badges
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Sub-scores
                      const Text(
                        'تفکیک شاخص‌های ارزیابی عملکرد:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      _buildIndicatorProgress('رضایت مستقیم شهروندان (وزن ۴۰٪)', sFeedback, Colors.blue),
                      const SizedBox(height: 10),
                      _buildIndicatorProgress('پاسخگویی به مطالبات مردمی (وزن ۲۵٪)', sResponse, Colors.green),
                      const SizedBox(height: 10),
                      _buildIndicatorProgress('فعالیت و پیگیری‌های پارلمانی (وزن ۲۰٪)', sActivity, Colors.purple),
                      const SizedBox(height: 10),
                      _buildIndicatorProgress('حضور در حوزه و ملاقات‌های عمومی (وزن ۱۵٪)', sPresence, Colors.orange),

                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      // Badges Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'مدال‌ها و نشان‌های کسب‌شده:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            '${PersianDigits.toPersian(badges.length)} نشان',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (badges.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: const Center(
                            child: Text(
                              'تاکنون نشانی به این نماینده تعلق نگرفته است.',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...badges.map((b) {
                          final title = b['title'] ?? b['name'] ?? '';
                          final desc = b['description'] ?? '';
                          final icon = b['icon'] ?? '🏅';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.withAlpha(15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.amber.withAlpha(70)),
                            ),
                            child: Row(
                              children: [
                                Text(icon, style: const TextStyle(fontSize: 22)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (desc.isNotEmpty)
                                        Text(
                                          desc,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),

                // Bottom Action: Register Feedback
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(10),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.rate_review, size: 18),
                      label: const Text(
                        'ثبت ارزیابی مردمی برای این نماینده',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final submitted = await RepFeedbackDialog.show(
                          context,
                          repId: repId,
                          repName: name,
                        );
                        if (submitted == true) {
                          _loadScoreboard();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIndicatorProgress(String label, double score, Color color) {
    final norm = (score / 100.0).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
            Text(
              '${PersianDigits.toPersian(score.toStringAsFixed(1))} / ۱۰۰',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: norm,
            minHeight: 6,
            backgroundColor: color.withAlpha(30),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  void _showFormulaInfo() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.calculate, color: AppColors.primary),
              SizedBox(width: 8),
              Text('فرمول ارزیابی جامع', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'امتیاز کل هر نماینده از ترکیب ۴ شاخص با ضرایب مشخص محاسبه می‌شود:',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
              SizedBox(height: 12),
              Text('۱. رضایت مستقیم شهروندان: ۴۰ درصد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('شامل میانگین امتیاز ۵ ستاره مردمی در سامانه پارلینک.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              SizedBox(height: 8),
              Text('۲. پاسخگویی به مطالبات: ۲۵ درصد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('نسبت پرونده‌ها و نامه‌های بررسی و پاسخ‌داده‌شده.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              SizedBox(height: 8),
              Text('۳. فعالیت پارلمانی: ۲۰ درصد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('تعداد نطق‌ها، فعالیت‌ها و شفافیت عملکرد در سامانه.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              SizedBox(height: 8),
              Text('۴. حضور در حوزه انتخابیه: ۱۵ درصد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('جلسات و ملاقات‌های عمومی با اقشار مختلف مردم.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              SizedBox(height: 12),
              Text(
                'مدال‌ها و نشان‌ها به‌صورت خودکار پس از رسیدن نماینده به حد نصاب‌های کیفی اعطا می‌شوند.',
                style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('متوجه شدم'),
            ),
          ],
        ),
      ),
    );
  }
}
