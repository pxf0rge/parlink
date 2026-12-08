import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/law_game/data/law_game_repository.dart';
import 'package:parlink_web/features/law_game/domain/law_game_models.dart';

class LawGameWebPage extends StatefulWidget {
  const LawGameWebPage({super.key});

  @override
  State<LawGameWebPage> createState() => _LawGameWebPageState();
}

class _LawGameWebPageState extends State<LawGameWebPage> {
  final _repo = LawGameRepository();
  bool _loading = true;
  String? _error;
  LawGameOverview? _overview;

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
      final res = await _repo.fetchOverview();
      if (!mounted) return;
      setState(() {
        _overview = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری بازی قوانین.';
        _loading = false;
      });
    }
  }

  void _showCategoryDetail(LawGameCategorySummary cat) async {
    showDialog(
      context: context,
      builder: (context) => _CategoryDetailDialog(category: cat, repo: _repo),
    );
  }

  Color _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  IconData _iconForSlug(String icon) => switch (icon) {
        'work' || 'work_outline' => Icons.work_outline_rounded,
        'family_restroom' || 'people' => Icons.family_restroom_rounded,
        'gavel' || 'balance' => Icons.gavel_rounded,
        'business' || 'store' => Icons.storefront_rounded,
        'home' || 'apartment' => Icons.home_work_outlined,
        'drive_eta' || 'directions_car' => Icons.directions_car_rounded,
        _ => Icons.menu_book_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final stats = _overview?.stats;
    final categories = _overview?.categories ?? [];
    final daily = _overview?.dailyLaw;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('بازی و یادگیری تعاملی قوانین'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                          children: [
                            // Stats HUD Card
                            if (stats != null)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.2),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.military_tech_rounded, color: AppColors.primaryLight, size: 30),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'سطح ${toPersianDigits(stats.level.toString())} · ${stats.levelTitle.isNotEmpty ? stats.levelTitle : "آشنا با حقوق شهروندی"}',
                                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${toPersianDigits(stats.xpToNextLevel.toString())} امتیاز تا سطح بعدی',
                                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.stars_rounded, color: Colors.amber, size: 20),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${toPersianDigits(stats.totalXp.toString())} XP',
                                                style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 14),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    const Divider(color: Colors.white12),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                                      children: [
                                        _hudStat('مراحل تکمیل‌شده', toPersianDigits(stats.completedLevels.toString()), Icons.check_circle_outline_rounded, Colors.greenAccent),
                                        _hudStat('توالی روزانه', '${toPersianDigits(stats.currentStreak.toString())} روز', Icons.local_fire_department_rounded, Colors.orangeAccent),
                                        _hudStat('نشان‌های افتخار', toPersianDigits(stats.badgeCount.toString()), Icons.workspace_premium_rounded, Colors.purpleAccent),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                            // Daily Law Card
                            if (daily != null) ...[
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.lightbulb_rounded, color: AppColors.primary, size: 24),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'قانون و نکته حقوقی روز',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            daily.title,
                                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            daily.summary,
                                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Categories / Worlds Section
                            const SizedBox(height: 24),
                            const Text(
                              'دنیاها و موضوعات حقوقی',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'با انتخاب هر موضوع وارد مسیر یادگیری و کوییزهای تعاملی شوید.',
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 16),

                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 520,
                                mainAxisExtent: 160,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                              itemCount: categories.length,
                              itemBuilder: (context, i) {
                                final cat = categories[i];
                                final color = _parseColor(cat.colorHex);
                                final pct = cat.progressPercent.clamp(0, 100);

                                return Material(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _showCategoryDetail(cat),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Icon(_iconForSlug(cat.icon), color: color, size: 24),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      cat.title,
                                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${toPersianDigits(cat.completedCount.toString())} از ${toPersianDigits(cat.levelCount.toString())} مرحله تکمیل شده',
                                                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                '${toPersianDigits(pct.toString())}%',
                                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            cat.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.4),
                                          ),
                                          const Spacer(),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: pct / 100.0,
                                              backgroundColor: AppColors.border,
                                              valueColor: AlwaysStoppedAnimation<Color>(color),
                                              minHeight: 6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
          ),
        ),
      ),
    );
  }

  Widget _hudStat(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }
}

class _CategoryDetailDialog extends StatefulWidget {
  const _CategoryDetailDialog({required this.category, required this.repo});
  final LawGameCategorySummary category;
  final LawGameRepository repo;

  @override
  State<_CategoryDetailDialog> createState() => _CategoryDetailDialogState();
}

class _CategoryDetailDialogState extends State<_CategoryDetailDialog> {
  bool _loading = true;
  LawGameCategoryDetail? _detail;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    try {
      final res = await widget.repo.fetchCategory(widget.category.id);
      if (!mounted) return;
      setState(() {
        _detail = res;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.category.title,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.category.description,
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('مراحل این بخش:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      : _detail == null || _detail!.levels.isEmpty
                          ? const Center(
                              child: Text(
                                'مرحله‌ای برای این بخش تعریف نشده است.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _detail!.levels.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final lvl = _detail!.levels[i];
                                final isCompleted = lvl.isCompleted;
                                final isLocked = lvl.isLocked;

                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isLocked ? AppColors.background : AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: isCompleted
                                            ? AppColors.primary
                                            : (isLocked ? AppColors.border : AppColors.secondary),
                                        child: Icon(
                                          isCompleted
                                              ? Icons.check
                                              : (isLocked ? Icons.lock_outline_rounded : Icons.play_arrow_rounded),
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'مرحله ${toPersianDigits((i + 1).toString())}: ${lvl.title}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                                color: isLocked ? AppColors.textMuted : AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (lvl.xpReward > 0)
                                        Text(
                                          '+${toPersianDigits(lvl.xpReward.toString())} XP',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.amber),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
