import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/law_game/data/law_game_repository.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/presentation/pages/law_game_level_page.dart';
import 'package:parlink/features/law_game/presentation/shell/law_game_shell.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_background.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_hud.dart';

class LawGamePathPage extends StatefulWidget {
  const LawGamePathPage({required this.categoryId, super.key});

  final int categoryId;

  @override
  State<LawGamePathPage> createState() => _LawGamePathPageState();
}

class _LawGamePathPageState extends State<LawGamePathPage> {
  final _repo = LawGameRepository();
  LawGameCategoryDetail? _detail;
  bool _loading = true;
  String? _error;
  bool _changed = false;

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
      final detail = await _repo.fetchCategory(widget.categoryId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری مسیر دنیا ناموفق بود.';
        _loading = false;
      });
    }
  }

  Color get _accent {
    final hex = _detail?.category.colorHex ?? '#0F766E';
    final value = hex.replaceFirst('#', '');
    if (value.length != 6) return LawGameColors.accent;
    return Color(int.parse('FF$value', radix: 16));
  }

  Future<void> _openLevel(LawGameLevelNode level) async {
    if (level.isLocked) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('این کاروانسرا هنوز قفل است. مرحله قبل را کامل کن.'),
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    final done = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, animation, _) {
          return FadeTransition(
            opacity: animation,
            child: LawGameLevelPage(levelId: level.id),
          );
        },
      ),
    );
    if (done == true) {
      _changed = true;
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final levels = _detail?.levels ?? const <LawGameLevelNode>[];
    return LawGameShell(
      accent: _loading ? LawGameColors.accent : _accent,
      backdrop: LawGameBackdrop.road,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            LawGameHudBar(
              title: _detail?.category.title ?? 'جاده یادگیری',
              subtitle: _detail == null
                  ? null
                  : '${toPersianDigits('${_detail!.category.completedCount}')} از ${toPersianDigits('${_detail!.category.levelCount}')} منزل',
              onBack: () => Navigator.of(context).pop(_changed),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: LawGameColors.accent,
                      ),
                    )
                  : _error != null
                      ? LawGameErrorView(message: _error!, onRetry: _load)
                      : levels.isEmpty
                          ? const LawGameEmptyView(
                              title: 'مرحله‌ای در این دنیا نیست',
                              subtitle: 'از پنل ادمین مرحله اضافه کنید.',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 48),
                              itemCount: levels.length,
                              itemBuilder: (context, index) {
                                final level = levels[index];
                                final alignRight = index.isEven;
                                final isLast = index == levels.length - 1;
                                return _RoadStageNode(
                                  level: level,
                                  index: index,
                                  alignRight: alignRight,
                                  accent: _accent,
                                  showConnector: !isLast,
                                  onTap: () => _openLevel(level),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadStageNode extends StatelessWidget {
  const _RoadStageNode({
    required this.level,
    required this.index,
    required this.alignRight,
    required this.accent,
    required this.showConnector,
    required this.onTap,
  });

  final LawGameLevelNode level;
  final int index;
  final bool alignRight;
  final Color accent;
  final bool showConnector;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = level.isLocked
        ? LawGameColors.textMuted
        : level.isCompleted
            ? LawGameColors.success
            : accent;

    return Column(
      children: [
        Align(
          alignment: alignRight
              ? const Alignment(0.72, 0)
              : const Alignment(-0.72, 0),
          child: GestureDetector(
            onTap: onTap,
            child: Column(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      ClipOval(
                        child: Image.asset(
                          LawGameColors.milestoneAsset,
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                          color: level.isLocked
                              ? Colors.black.withValues(alpha: 0.35)
                              : null,
                          colorBlendMode:
                              level.isLocked ? BlendMode.saturation : null,
                          errorBuilder: (_, _, _) => Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: LawGameColors.voidLift,
                              border: Border.all(color: color, width: 3),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: level.isLocked
                              ? LawGameColors.voidLift.withValues(alpha: 0.9)
                              : color.withValues(alpha: 0.92),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 2,
                          ),
                          boxShadow: level.isLocked
                              ? null
                              : [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Icon(
                          level.isCompleted
                              ? Icons.check_rounded
                              : level.isLocked
                                  ? Icons.lock_rounded
                                  : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: LawGameColors.card.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: color.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            toPersianDigits('${index + 1}'),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: 176,
                  child: LawGameGlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    borderRadius: 16,
                    borderColor: color.withValues(alpha: 0.35),
                    glowColor: level.isLocked ? null : color,
                    child: Column(
                      children: [
                        Text(
                          level.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: level.isLocked
                                ? LawGameColors.textMuted
                                : LawGameColors.textPrimary,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          level.isLocked
                              ? 'قفل'
                              : '+${toPersianDigits('${level.xpReward}')} XP',
                          style: TextStyle(
                            color: color,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showConnector)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: CustomPaint(
              size: const Size(48, 40),
              painter: _RoadConnectorPainter(
                accent: accent.withValues(alpha: 0.55),
                curveRight: alignRight,
              ),
            ),
          ),
      ],
    );
  }
}

class _RoadConnectorPainter extends CustomPainter {
  _RoadConnectorPainter({required this.accent, required this.curveRight});

  final Color accent;
  final bool curveRight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(size.width / 2, 0);
    final dx = curveRight ? size.width * 0.35 : -size.width * 0.35;
    path.quadraticBezierTo(
      size.width / 2 + dx,
      size.height / 2,
      size.width / 2,
      size.height,
    );
    canvas.drawPath(path, paint);

    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final t = (i + 0.5) / 4;
      final y = size.height * t;
      final x = size.width / 2 +
          dx * math.sin(t * math.pi);
      canvas.drawCircle(Offset(x, y), 1.8, dash);
    }
  }

  @override
  bool shouldRepaint(covariant _RoadConnectorPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.curveRight != curveRight;
  }
}
