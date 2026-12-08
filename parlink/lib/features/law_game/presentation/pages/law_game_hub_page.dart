import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/home/presentation/utils/home_icon_mapper.dart';
import 'package:parlink/features/law_game/data/law_game_repository.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/presentation/pages/law_game_path_page.dart';
import 'package:parlink/features/law_game/presentation/shell/law_game_shell.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_button.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_hud.dart';

class LawGameHubPage extends StatefulWidget {
  const LawGameHubPage({super.key});

  @override
  State<LawGameHubPage> createState() => _LawGameHubPageState();
}

class _LawGameHubPageState extends State<LawGameHubPage>
    with SingleTickerProviderStateMixin {
  final _repo = LawGameRepository();
  LawGameOverview? _overview;
  bool _loading = true;
  String? _error;
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _load();
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await _repo.fetchOverview();
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _loading = false;
      });
      if (mounted && lawGameReduceMotion(context)) {
        _intro.value = 1;
      } else {
        _intro.forward(from: 0);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری دنیای قوانین ناموفق بود.';
        _loading = false;
      });
    }
  }

  Color _parseColor(String hex) {
    final value = hex.replaceFirst('#', '');
    if (value.length == 6) {
      return Color(int.parse('FF$value', radix: 16));
    }
    return LawGameColors.accent;
  }

  LawGameCategorySummary? get _continueCategory {
    final categories = _overview?.categories ?? [];
    for (final category in categories) {
      if (category.completedCount < category.levelCount) return category;
    }
    return categories.isEmpty ? null : categories.first;
  }

  Future<void> _openCategory(LawGameCategorySummary category) async {
    await LawGameFeedback.tap();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final refreshed = await navigator.push<bool>(
      PageRouteBuilder(
        transitionDuration: lawGameAnim(
          context,
          normal: const Duration(milliseconds: 420),
          reduced: const Duration(milliseconds: 120),
        ),
        reverseTransitionDuration: lawGameAnim(
          context,
          normal: const Duration(milliseconds: 280),
          reduced: const Duration(milliseconds: 100),
        ),
        pageBuilder: (_, animation, _) {
          return FadeTransition(
            opacity: animation,
            child: LawGamePathPage(categoryId: category.id),
          );
        },
      ),
    );
    if (refreshed == true && mounted) {
      await _load();
    }
  }

  void _showBadges() {
    final badges = _overview?.badges ?? [];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: LawGameColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'نشان‌های تو',
                  style: TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 12),
                if (badges.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'هنوز نشانی باز نشده. مراحل را کامل کن.',
                      style: TextStyle(color: LawGameColors.textMuted),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: badges.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final b = badges[i];
                        return LawGameGlassCard(
                          padding: const EdgeInsets.all(14),
                          glowColor: LawGameColors.gold,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.emoji_events_rounded,
                                color: LawGameColors.gold,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.title,
                                      style: const TextStyle(
                                        color: LawGameColors.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      b.description,
                                      style: const TextStyle(
                                        color: LawGameColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (b.xpBonus > 0)
                                Text(
                                  '+${toPersianDigits('${b.xpBonus}')}',
                                  style: const TextStyle(
                                    color: LawGameColors.gold,
                                    fontWeight: FontWeight.w900,
                                  ),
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LawGameShell(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: LawGameColors.accent),
              )
            : _error != null
                ? LawGameErrorView(message: _error!, onRetry: _load)
                : RefreshIndicator(
                    color: LawGameColors.accent,
                    backgroundColor: LawGameColors.card,
                    onRefresh: _load,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: LawGameHudBar(
                            title: 'دنیای قوانین',
                            subtitle: 'دانش حقوقی، تجربه بازی',
                            onBack: () => Navigator.of(context).maybePop(),
                            xpLabel: toPersianDigits('${_overview!.stats.totalXp}'),
                            streakLabel: toPersianDigits(
                              '${_overview!.stats.currentStreak}',
                            ),
                            backAtEnd: true,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: FadeTransition(
                            opacity: _intro,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LawGameXpBar(
                                    level: _overview!.stats.level,
                                    levelTitle: _overview!.stats.levelTitle,
                                    totalXp: _overview!.stats.totalXp,
                                    xpToNextLevel: _overview!.stats.xpToNextLevel,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: LawGameStatPill(
                                          icon: Icons.local_fire_department_rounded,
                                          value: toPersianDigits(
                                            '${_overview!.stats.currentStreak}',
                                          ),
                                          label: 'استریک روزانه',
                                          color: LawGameColors.danger,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: LawGameStatPill(
                                          icon: Icons.flag_circle_rounded,
                                          value: toPersianDigits(
                                            '${_overview!.stats.completedLevels}',
                                          ),
                                          label: 'مرحله کامل',
                                          color: LawGameColors.teal,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: _showBadges,
                                          child: LawGameStatPill(
                                            icon: Icons.emoji_events_rounded,
                                            value: toPersianDigits(
                                              '${_overview!.stats.badgeCount}',
                                            ),
                                            label: 'نشان',
                                            color: LawGameColors.gold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_continueCategory != null) ...[
                                    const SizedBox(height: 16),
                                    LawGameButton(
                                      label:
                                          'ادامه سفر · ${_continueCategory!.title}',
                                      icon: Icons.play_arrow_rounded,
                                      variant: LawGameButtonVariant.gold,
                                      onPressed: () =>
                                          _openCategory(_continueCategory!),
                                    ),
                                  ],
                                  if (_overview!.dailyLaw != null) ...[
                                    const SizedBox(height: 16),
                                    _DailyChallengeCard(
                                      dailyLaw: _overview!.dailyLaw!,
                                    ),
                                  ],
                                  const SizedBox(height: 22),
                                  const Text(
                                    'دنیاهای یادگیری',
                                    style: TextStyle(
                                      color: LawGameColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                      shadows: [
                                        Shadow(
                                          color: Color(0x66FFF8F0),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'هر دنیا یک مسیر مرحله‌ای برای تسلط بر قوانین است.',
                                    style: TextStyle(
                                      color: LawGameColors.textSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      shadows: [
                                        Shadow(
                                          color: Color(0x88FFF8F0),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_overview!.categories.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: LawGameEmptyView(
                              title: 'هنوز دنیایی فعال نیست',
                              subtitle:
                                  'محتوای بازی از پنل ادمین اضافه می‌شود.',
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 36),
                            sliver: BuildingSliverList(
                              itemCount: _overview!.categories.length,
                              reduceMotion: lawGameReduceMotion(context),
                              itemBuilder: (context, index) {
                                final category = _overview!.categories[index];
                                return _WorldCard(
                                  category: category,
                                  color: _parseColor(category.colorHex),
                                  onTap: () => _openCategory(category),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

/// لیست با انیمیشن ورود؛ در reduced motion بدون Tween.
class BuildingSliverList extends StatelessWidget {
  const BuildingSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.reduceMotion,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return SliverList.separated(
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final child = itemBuilder(context, index);
        if (reduceMotion) return child;
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 380 + index * 70),
          curve: Curves.easeOutCubic,
          builder: (context, value, animatedChild) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - value)),
                child: animatedChild,
              ),
            );
          },
          child: child,
        );
      },
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({required this.dailyLaw});

  final LawGameDailyLaw dailyLaw;

  @override
  Widget build(BuildContext context) {
    return LawGameGlassCard(
      glowColor: LawGameColors.gold,
      borderColor: LawGameColors.gold.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LawGameColors.goldGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'چالش روزانه',
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.auto_awesome, color: LawGameColors.gold, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            dailyLaw.title,
            style: const TextStyle(
              color: LawGameColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            dailyLaw.summary,
            style: const TextStyle(
              color: LawGameColors.textSecondary,
              height: 1.55,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.category,
    required this.color,
    required this.onTap,
  });

  final LawGameCategorySummary category;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = (category.progressPercent / 100).clamp(0.0, 1.0);
    return LawGameGlassCard(
      onTap: onTap,
      glowColor: color,
      borderColor: color.withValues(alpha: 0.35),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    LawGameColors.worldCardAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(color: color),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          color.withValues(alpha: 0.15),
                          color.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Icon(
                      HomeIconMapper.icon(category.icon),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title,
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: LawGameColors.textMuted,
                    fontSize: 12.2,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: LawGameColors.voidLift.withValues(alpha: 0.6),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${toPersianDigits('${category.completedCount}')} از ${toPersianDigits('${category.levelCount}')} منزل · ${toPersianDigits('${category.progressPercent}')}٪',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_left_rounded, color: color.withValues(alpha: 0.9)),
        ],
      ),
    );
  }
}
