import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_record_card.dart';

class SharafStudentTaskScreen extends StatefulWidget {
  final SharafRepository? repository;
  final int? initialTaskId;

  const SharafStudentTaskScreen({
    super.key,
    this.repository,
    this.initialTaskId,
  });

  @override
  State<SharafStudentTaskScreen> createState() =>
      _SharafStudentTaskScreenState();
}

class _SharafStudentTaskScreenState extends State<SharafStudentTaskScreen> {
  late final SharafRepository _repo;
  bool _isLoading = true;
  bool _isClaiming = false;
  String? _error;

  static const int _kLoopMultiplier = 1000;

  List<Map<String, dynamic>> _tasks = [];
  int? _selectedTaskId;
  int _activeIndex = 0;
  int _virtualPage = 0;
  int _impactScore = 0;
  PageController? _pageController;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _selectedTaskId = widget.initialTaskId;
    _loadTasks();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  int get _currentPageIndex {
    if (_tasks.isEmpty) return 0;
    final idx = _tasks.indexWhere((t) => _asInt(t['id']) == _selectedTaskId);
    return idx >= 0 ? idx : 0;
  }

  void _syncPageController(int targetIndex) {
    final useCarousel = _tasks.length > 1;
    final desiredFraction = useCarousel ? 0.84 : 1.0;
    final desiredStart = useCarousel
        ? _tasks.length * _kLoopMultiplier + targetIndex
        : targetIndex;

    if (_pageController == null ||
        !_pageController!.hasClients ||
        (_pageController!.viewportFraction - desiredFraction).abs() > 0.001) {
      _pageController?.dispose();
      _virtualPage = desiredStart;
      _pageController = PageController(
        initialPage: desiredStart,
        viewportFraction: desiredFraction,
      );
      return;
    }

    final controller = _pageController!;
    if (useCarousel) {
      final current = controller.page?.round() ?? _virtualPage;
      if ((current % _tasks.length) != targetIndex) {
        final nextPage = _computeShortestTargetPage(current, targetIndex);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && controller.hasClients) {
            controller.jumpToPage(nextPage);
          }
        });
      }
    }
  }

  int _computeShortestTargetPage(int currentVirtual, int targetTaskIndex) {
    final len = _tasks.length;
    if (len <= 1) return 0;
    final currentMod = currentVirtual % len;
    var diff = targetTaskIndex - currentMod;
    if (diff > len / 2) diff -= len;
    if (diff < -len / 2) diff += len;
    return currentVirtual + diff;
  }

  void _animateToVirtualPage(int virtualPage) {
    if (_tasks.isEmpty) return;
    final controller = _pageController;
    if (controller != null && controller.hasClients) {
      controller.animateToPage(
        virtualPage,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      final mod = virtualPage % _tasks.length;
      setState(() {
        _virtualPage = virtualPage;
        _activeIndex = mod;
        _selectedTaskId = _asInt(_tasks[mod]['id']);
      });
    }
  }

  void _animateToTask(int targetTaskIndex) {
    if (targetTaskIndex < 0 || targetTaskIndex >= _tasks.length) return;
    final current = _pageController?.hasClients == true
        ? (_pageController!.page?.round() ?? _virtualPage)
        : _virtualPage;
    _animateToVirtualPage(_computeShortestTargetPage(current, targetTaskIndex));
  }

  Future<void> _loadTasks({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final res = await _repo.getStudentTasks();
      final rawTasks = res['tasks'] as List<dynamic>? ?? const [];
      final parsedTasks = rawTasks.whereType<Map<String, dynamic>>().toList();
      final rawScore = res['impact_score'];
      final score = rawScore is int
          ? rawScore
          : int.tryParse(rawScore?.toString() ?? '') ?? _impactScore;

      if (!mounted) return;
      setState(() {
        _tasks = parsedTasks;
        _impactScore = score;
        if (_tasks.isNotEmpty) {
          final hasSelected =
              _selectedTaskId != null &&
              _tasks.any((t) => _asInt(t['id']) == _selectedTaskId);
          if (!hasSelected) {
            _selectedTaskId = _asInt(_tasks.first['id']);
          }
          _activeIndex = _currentPageIndex;
          _syncPageController(_activeIndex);
        } else {
          _activeIndex = 0;
        }
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent || _tasks.isEmpty) {
        setState(() {
          _isLoading = false;
          _error = 'خطا در دریافت اطلاعات فعالیت‌های دانشجویی از سرور: $e';
        });
      }
    }
  }

  Map<String, dynamic>? get _selectedTask {
    if (_tasks.isEmpty) return null;
    for (final t in _tasks) {
      if (_asInt(t['id']) == _selectedTaskId) return t;
    }
    return _tasks.first;
  }

  int _asInt(dynamic raw) =>
      raw is int ? raw : int.tryParse(raw?.toString() ?? '') ?? 0;

  Future<void> _handleTaskAction(Map<String, dynamic> task) async {
    final taskId = _asInt(task['id']);
    final isClaimed = task['is_claimed'] == true;
    final issueId = task['issue_id']?.toString() ?? 'water';
    final issueTitle = task['issue_title']?.toString() ?? '';
    final taskTitle = task['title_fa']?.toString() ?? '';
    final formKind = task['form_kind']?.toString() ?? 'assignment';

    if (isClaimed) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      final subs = (task['submissions'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      SharafRecordModel? draftRec;
      for (final s in subs) {
        if ((s['status']?.toString() ?? '') == 'draft') {
          draftRec = SharafRecordModel.fromJson(s);
          break;
        }
      }
      await SharafNav.push(
        context,
        SharafFormScreen(
          kind: draftRec?.kind ?? formKind,
          issueId: draftRec?.issueId ?? issueId,
          issueTitle: draftRec?.issueTitle ?? (issueTitle.isNotEmpty ? issueTitle : taskTitle),
          initialTitle: draftRec == null && taskTitle.isNotEmpty ? 'گزارش: $taskTitle' : null,
          extraFields: {'student_task_id': taskId.toString()},
          editingRecord: draftRec,
          returnToPreviousOnSubmit: true,
          repository: _repo,
        ),
      );
      if (mounted) {
        await _loadTasks(silent: true);
        AppShellNav.notifyProfileUpdated();
      }
      return;
    }

    setState(() => _isClaiming = true);
    try {
      final res = await _repo.claimStudentTask(taskId);
      if (!mounted) return;
      final msg =
          res['message']?.toString() ??
          'فعالیت آغاز شد. می‌توانید نتیجه را آماده و ارسال فرمایید.';
      final awarded = _asInt(res['points_awarded']);
      final newScore = _asInt(res['new_impact_score']);
      setState(() {
        _isClaiming = false;
        if (newScore > 0) _impactScore = newScore;
      });
      await _loadTasks(silent: true);
      AppShellNav.notifyProfileUpdated();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(awarded > 0 ? '$msg (+$awarded امتیاز)' : msg),
          backgroundColor: const Color(0xFF00A898),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isClaiming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت شروع فعالیت: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECF6F5),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: const Color(0xFF00A898),
            onRefresh: () => _loadTasks(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: SharafBackHeader(
                      title: 'فعالیت‌های دانشجویی',
                      icon: Icons.arrow_forward_ios_rounded,
                      iconSize: 14,
                      buttonSize: 32,
                      titleFontSize: 16,
                      titleColor: const Color(0xFF0F1E19),
                      borderColor: const Color(0xFFD6EBE4),
                      borderRadius: 10,
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF00A898),
                        ),
                      ),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildErrorState(),
                    )
                  else if (_tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildEmptyState(),
                    )
                  else ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildScoreSummaryBanner(),
                    ),
                    const SizedBox(height: 14),
                    _buildTaskCarousel(),
                    if (_selectedTask != null) ...[
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildSubmissionsSection(_selectedTask!),
                      ),
                    ],
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        children: [
          const Icon(
            Iconsax.danger_copy,
            size: 40,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(height: 10),
          Text(
            _error ?? 'خطا در برقراری ارتباط با سرور',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF374151),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          AppSemantics(
            identifier: SemanticsIds.sharafStudentTaskRefresh,
            label: 'تلاش مجدد',
            button: true,
            child: ElevatedButton.icon(
              onPressed: () => _loadTasks(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A898),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(
                'تلاش مجدد',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: const Column(
        children: [
          Icon(
            Iconsax.book_copy,
            size: 42,
            color: Color(0xFF00A898),
          ),
          SizedBox(height: 10),
          Text(
            'در حال حاضر فعالیت فعالی برای ثبت وجود ندارد',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'با تعریف فراخوان‌های جدید کارگروه‌های مجلس، فعالیت‌های جدید در این صفحه نمایش داده می‌شوند.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              color: Color(0xFF5A6570),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSummaryBanner() {
    final claimedCount = _tasks.where((t) => t['is_claimed'] == true).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F6F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCDE7DC)),
      ),
      child: Row(
        children: [
          const Icon(
            Iconsax.award_copy,
            size: 20,
            color: Color(0xFF00A898),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$_impactScore امتیاز اثرگذاری · $claimedCount از ${_tasks.length} فعالیت آغاز شده',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0D5C4A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCarousel() {
    if (_tasks.length <= 1) {
      final single = _tasks.first;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _buildMainCard(single, index: 0, isActive: true),
      );
    }

    final activeMod = _activeIndex % _tasks.length;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const fraction = 0.84;
            final maxWidth = constraints.maxWidth;
            final cardWidth = (maxWidth * fraction) - 12;
            final controller = _pageController!;

            final measurer = ExcludeSemantics(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1.0,
                child: SizedBox(
                  width: cardWidth,
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      for (var i = 0; i < _tasks.length; i++)
                        _buildMainCard(
                          _tasks[i],
                          index: i,
                          isActive: true,
                          measureOnly: true,
                        ),
                    ],
                  ),
                ),
              ),
            );

            final pageView = PageView.builder(
              controller: controller,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (virtualIdx) {
                final mod = virtualIdx % _tasks.length;
                setState(() {
                  _virtualPage = virtualIdx;
                  _activeIndex = mod;
                  _selectedTaskId = _asInt(_tasks[mod]['id']);
                });
              },
              itemBuilder: (context, virtualIdx) {
                final mod = virtualIdx % _tasks.length;
                final isCenter = virtualIdx == _virtualPage;
                return AnimatedBuilder(
                  animation: controller,
                  builder: (context, child) {
                    double page = _virtualPage.toDouble();
                    if (controller.hasClients &&
                        controller.position.haveDimensions) {
                      page = controller.page ?? _virtualPage.toDouble();
                    }
                    final distance = (page - virtualIdx).abs().clamp(0.0, 1.0);
                    final scale = 1.0 - (distance * 0.06);
                    return Transform.scale(
                      scale: scale,
                      alignment: Alignment.center,
                      child: child,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: isCenter
                            ? null
                            : () => _animateToVirtualPage(virtualIdx),
                        child: IgnorePointer(
                          ignoring: !isCenter,
                          child: _buildMainCard(
                            _tasks[mod],
                            index: mod,
                            isActive: isCenter,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );

            return _CarouselAutoHeight(
              measurer: measurer,
              pageView: pageView,
            );
          },
        ),
        const SizedBox(height: 8),
        _buildCarouselDots(activeMod),
      ],
    );
  }

  Widget _buildCarouselDots(int activeMod) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _tasks.length; i++)
                GestureDetector(
                  onTap: () => _animateToTask(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == activeMod ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == activeMod
                          ? const Color(0xFF00A898)
                          : const Color(0xFFC2DDD3),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'برای جابه‌جایی بین فعالیت‌ها، کارت را به چپ یا راست بکشید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              color: Color(0xFF5A6570),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainCard(
    Map<String, dynamic> task, {
    required int index,
    required bool isActive,
    bool measureOnly = false,
  }) {
    final badgeLabel = task['badge_label_fa']?.toString() ?? '';
    final issueTitle = task['issue_title']?.toString() ?? '';
    final commissionName = task['commission_name']?.toString() ?? '';
    final title = task['title_fa']?.toString() ?? '';
    final summary = task['summary_fa']?.toString() ?? '';
    final expectedOutput = task['expected_output_fa']?.toString() ?? '';
    final mentor = task['mentor_name_fa']?.toString() ?? '';
    final reward = _asInt(task['points_reward']);
    final isClaimed = task['is_claimed'] == true;
    final claimStatus = task['claim_status']?.toString() ?? 'none';
    final rawApproaches = task['approaches'] as List<dynamic>? ?? const [];
    final approaches = rawApproaches.whereType<Map<String, dynamic>>().toList();

    final cardContent = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isActive ? Colors.white : const Color(0xFFF6FBF9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isActive
              ? const Color(0xFF00A898).withAlpha(85)
              : const Color(0xFF9AC8B8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D5C4A).withAlpha(isActive ? 18 : 8),
            blurRadius: isActive ? 18 : 8,
            offset: Offset(0, isActive ? 6 : 2),
          ),
        ],
      ),
      child: Opacity(
        opacity: isActive ? 1.0 : 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (badgeLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9E6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              if (issueTitle.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F6F1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    issueTitle,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF00A898),
                    ),
                  ),
                ),
              if (reward > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '+$reward امتیاز',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3730A3),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F1E19),
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              summary,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                height: 1.6,
                color: Color(0xFF334E45),
              ),
            ),
          ],
          if (approaches.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (var i = 0; i < approaches.length; i++) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      approaches[i]['title']?.toString() ?? '',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F1E19),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      approaches[i]['body']?.toString() ?? '',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        height: 1.55,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              if (i < approaches.length - 1) const SizedBox(height: 12),
            ],
          ],
          if (expectedOutput.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'خروجی موردانتظار',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0D5C4A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              expectedOutput,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                height: 1.5,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
          if (mentor.isNotEmpty || commissionName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (mentor.isNotEmpty) 'راهنما: $mentor',
                if (commissionName.isNotEmpty) commissionName,
              ].join(' · '),
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF5A6570),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Builder(
            builder: (context) {
              final actionLabel = !isClaimed
                  ? 'این فعالیت را شروع می‌کنم'
                  : (claimStatus == 'submitted' || claimStatus == 'reviewed'
                        ? 'ارسال گزارش جدید برای این فعالیت'
                        : 'ادامه و ارسال فعالیت');
              final button = SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: (!isActive || _isClaiming)
                      ? (isActive ? null : () {})
                      : () => _handleTaskAction(task),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00A898),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: (_isClaiming && isActive)
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          actionLabel,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              );
              if (!isActive || measureOnly) {
                return button;
              }
              return AppSemantics(
                identifier: SemanticsIds.sharafStudentTaskAction,
                label: actionLabel,
                button: true,
                child: button,
              );
            },
          ),
        ],
      ),
      ),
    );

    if (measureOnly || !isActive) {
      return cardContent;
    }
    return AppSemantics(
      identifier: SemanticsIds.sharafStudentTaskCard(_asInt(task['id'])),
      label: title,
      selected: true,
      child: cardContent,
    );
  }

  Widget _buildSubmissionsSection(Map<String, dynamic> task) {
    final rawSubs = task['submissions'] as List<dynamic>? ?? const [];
    final submissions = rawSubs
        .whereType<Map<String, dynamic>>()
        .map(SharafRecordModel.fromJson)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'سوابق ارسال و بازخورد راهنما',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F1E19),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${submissions.length} مورد',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF5A6570),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (submissions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD6EBE4)),
            ),
            child: const Text(
              'هنوز گزارشی برای این فعالیت ثبت نکرده‌اید. پس از شروع فعالیت، تحلیل خود را ثبت کنید تا داوری و امتیازدهی انجام شود.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                height: 1.55,
                color: Color(0xFF4B635A),
              ),
            ),
          )
        else
          for (final rec in submissions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppSemantics(
                identifier: SemanticsIds.sharafStudentTaskSubmission(rec.id),
                label: rec.title,
                child: SharafRecordCard(
                  record: rec,
                  repository: _repo,
                  onRefreshNeeded: () {
                    _loadTasks(silent: true);
                    AppShellNav.notifyProfileUpdated();
                  },
                ),
              ),
            ),
      ],
    );
  }
}

class _CarouselAutoHeight extends MultiChildRenderObjectWidget {
  _CarouselAutoHeight({
    required Widget measurer,
    required Widget pageView,
  }) : super(children: [measurer, pageView]);

  @override
  MultiChildRenderObjectElement createElement() =>
      _CarouselAutoHeightElement(this);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _CarouselAutoHeightRenderBox();
}

class _CarouselAutoHeightElement extends MultiChildRenderObjectElement {
  _CarouselAutoHeightElement(super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    if (children.isNotEmpty) {
      visitor(children.last);
    }
  }
}

class _CarouselAutoHeightParentData
    extends ContainerBoxParentData<RenderBox> {}

class _CarouselAutoHeightRenderBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CarouselAutoHeightParentData>,
        RenderBoxContainerDefaultsMixin<
          RenderBox,
          _CarouselAutoHeightParentData
        > {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CarouselAutoHeightParentData) {
      child.parentData = _CarouselAutoHeightParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final measurer = firstChild;
    if (measurer == null) return constraints.smallest;
    final measurerSize = measurer.getDryLayout(
      BoxConstraints(
        minWidth: constraints.maxWidth,
        maxWidth: constraints.maxWidth,
      ),
    );
    return Size(constraints.maxWidth, measurerSize.height + 16);
  }

  @override
  void performLayout() {
    final measurer = firstChild;
    final pageView = measurer != null ? childAfter(measurer) : null;
    if (measurer == null || pageView == null) {
      size = constraints.smallest;
      return;
    }

    measurer.layout(
      BoxConstraints(
        minWidth: constraints.maxWidth,
        maxWidth: constraints.maxWidth,
      ),
      parentUsesSize: true,
    );
    final resolvedHeight = measurer.size.height + 16;

    pageView.layout(
      BoxConstraints.tightFor(
        width: constraints.maxWidth,
        height: resolvedHeight,
      ),
      parentUsesSize: true,
    );

    size = Size(constraints.maxWidth, resolvedHeight);
  }

  @override
  bool paintsChild(covariant RenderObject child) => child == lastChild;

  @override
  void paint(PaintingContext context, Offset offset) {
    final pageView = lastChild;
    if (pageView != null) {
      context.paintChild(pageView, offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final pageView = lastChild;
    if (pageView == null) return false;
    return pageView.hitTest(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    final pageView = lastChild;
    if (pageView != null) {
      visitor(pageView);
    }
  }
}
