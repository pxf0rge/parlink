import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/virtual_session/data/virtual_sessions_repository.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_model.dart';
import 'package:parlink/features/virtual_session/presentation/pages/citizen_live_session_page.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_session_detail_page.dart';

/// صفحه فید جلسات مجازی شهروندان (جلسات حوزه/شورا و جلسات من).
class VirtualSessionsFeedPage extends StatefulWidget {
  const VirtualSessionsFeedPage({
    super.key,
    this.isCouncil = false,
    this.cityId,
  });

  final bool isCouncil;
  final int? cityId;

  @override
  State<VirtualSessionsFeedPage> createState() => _VirtualSessionsFeedPageState();
}

class _VirtualSessionsFeedPageState extends State<VirtualSessionsFeedPage>
    with SingleTickerProviderStateMixin {
  final VirtualSessionsRepository _repo = VirtualSessionsRepository();
  late final TabController _tabController;

  List<VirtualSessionItem> _feedSessions = const [];
  List<VirtualSessionItem> _mineSessions = const [];
  bool _feedLoading = true;
  bool _mineLoading = true;
  String? _feedError;
  String? _mineError;

  final Set<int> _togglingIds = <int>{};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadFeed();
    _loadMine();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFeed() async {
    setState(() {
      _feedLoading = true;
      _feedError = null;
    });
    try {
      final list = await _repo.fetchFeed(
        isCouncil: widget.isCouncil,
        cityId: widget.cityId,
      );
      if (!mounted) return;
      setState(() {
        _feedSessions = list;
        _feedLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _feedError = e.message;
        _feedLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedError = 'خطا در بارگذاری جلسات حوزه.';
        _feedLoading = false;
      });
    }
  }

  Future<void> _loadMine() async {
    setState(() {
      _mineLoading = true;
      _mineError = null;
    });
    try {
      final list = await _repo.fetchMine();
      if (!mounted) return;
      setState(() {
        _mineSessions = list;
        _mineLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _mineError = e.message;
        _mineLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mineError = 'خطا در بارگذاری جلسات من.';
        _mineLoading = false;
      });
    }
  }

  Future<void> _toggleReminder(VirtualSessionItem item) async {
    if (_togglingIds.contains(item.id)) return;
    setState(() => _togglingIds.add(item.id));
    try {
      final reminded = await _repo.toggleReminder(item.id);
      if (!mounted) return;
      final updated = item.copyWith(remindedByMe: reminded);
      setState(() {
        _feedSessions =
            _feedSessions.map((s) => s.id == item.id ? updated : s).toList();
        _mineSessions =
            _mineSessions.map((s) => s.id == item.id ? updated : s).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reminded
                ? 'یادآوری برای این جلسه فعال شد.'
                : 'یادآوری جلسه لغو شد.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در تغییر وضعیت یادآوری.'),
          duration: Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _togglingIds.remove(item.id));
      }
    }
  }

  void _openDetail(VirtualSessionItem item) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => VirtualSessionDetailPage(sessionId: item.id),
          ),
        )
        .then((_) {
          _loadFeed();
          _loadMine();
        });
  }

  List<VirtualSessionItem> _sortSessions(List<VirtualSessionItem> items) {
    final sorted = List<VirtualSessionItem>.from(items);
    sorted.sort((a, b) {
      final aRank = _statusRank(a.status);
      final bRank = _statusRank(b.status);
      if (aRank != bRank) return aRank.compareTo(bRank);
      if (a.isScheduled && b.isScheduled) {
        return (a.scheduledAt ?? '').compareTo(b.scheduledAt ?? '');
      }
      return b.id.compareTo(a.id);
    });
    return sorted;
  }

  int _statusRank(String status) => switch (status) {
        'live' => 0,
        'scheduled' => 1,
        'ended' => 2,
        'cancelled' => 3,
        _ => 4,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: widget.isCouncil ? 'جلسه‌های مجازی شورای شهر' : 'جلسه‌های مجازی',
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelColor: AppColors.primaryDark,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: [
            Tab(text: widget.isCouncil ? 'جلسات شورا' : 'جلسات حوزه'),
            const Tab(text: 'جلسات من'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSessionListTab(
            items: _sortSessions(_feedSessions),
            isLoading: _feedLoading,
            errorMessage: _feedError,
            onRefresh: _loadFeed,
            emptyTitle: widget.isCouncil
                ? 'جلسه مجازی فعالی برای شورای شهر یافت نشد'
                : 'در حال حاضر جلسه‌ای در حوزه شما برگزار نمی‌شود',
            emptySubtitle: widget.isCouncil
                ? 'جلسات زنده و زمان‌بندی‌شده اعضای شورای اسلامی شهر در این بخش قرار می‌گیرند.'
                : 'جلسات نمایندگان حوزه شما پس از زمان‌بندی در این بخش نمایش داده می‌شوند.',
            emptyIcon: Icons.videocam_off_outlined,
          ),
          _buildSessionListTab(
            items: _sortSessions(_mineSessions),
            isLoading: _mineLoading,
            errorMessage: _mineError,
            onRefresh: _loadMine,
            emptyTitle: 'هنوز در جلسه‌ای عضو نشده‌اید',
            emptySubtitle:
                'با فعال‌سازی یادآوری یا پیوستن به جلسات، آنها در این برگه ذخیره می‌شوند.',
            emptyIcon: Icons.event_busy_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildSessionListTab({
    required List<VirtualSessionItem> items,
    required bool isLoading,
    required String? errorMessage,
    required Future<void> Function() onRefresh,
    required String emptyTitle,
    required String emptySubtitle,
    required IconData emptyIcon,
  }) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRefresh,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * 0.15),
            Icon(emptyIcon, size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              emptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              emptySubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          return _buildSessionCard(item);
        },
      ),
    );
  }

  Widget _buildSessionCard(VirtualSessionItem item) {
    final isToggling = _togglingIds.contains(item.id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetail(item),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isLive
                  ? const Color(0xFFFCA5A5)
                  : AppColors.border,
              width: item.isLive ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Rep info & Status Chip
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildRepAvatar(item),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.repName.isNotEmpty ? item.repName : 'نماینده مجلس',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.electoralDistrict != null &&
                            item.electoralDistrict!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  item.electoralDistrict!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(item),
                ],
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),

              // Description snippet
              if (item.description != null &&
                  item.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.description!.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Meta row: Date or Participant info
              _buildMetaInfoRow(item),

              const SizedBox(height: 14),

              // Action button row
              _buildActionButton(item, isToggling),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRepAvatar(VirtualSessionItem item) {
    if (item.repAvatar != null && item.repAvatar!.trim().isNotEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.backgroundAccent,
        backgroundImage: appCachedImageProvider(item.repAvatar!),
        child: item.repName.isNotEmpty
            ? Text(
                item.repName[0],
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
      child: Text(
        item.repName.isNotEmpty ? item.repName[0] : 'ن',
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatusChip(VirtualSessionItem item) {
    if (item.isLive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PulsingRedDot(),
            SizedBox(width: 6),
            Text(
              'در حال پخش',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (item.isScheduled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 13,
              color: AppColors.primaryDark,
            ),
            SizedBox(width: 4),
            Text(
              'زمان‌بندی‌شده',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (item.isEnded) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 13,
              color: AppColors.textMuted,
            ),
            SizedBox(width: 4),
            Text(
              'پایان‌یافته',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        item.statusLabel,
        style: const TextStyle(
          color: Color(0xFFDC2626),
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildMetaInfoRow(VirtualSessionItem item) {
    final scheduledFormatted = _formatDateTime(item.scheduledAt);

    return Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (scheduledFormatted.isNotEmpty)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                scheduledFormatted,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        if (item.isLive)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.remove_red_eye_outlined,
                size: 14,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(width: 5),
              Text(
                '${toPersianNumber(item.liveParticipants)} نفر در حال مشاهده',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        if (item.isEnded && item.peakParticipants > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.groups_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                '${toPersianNumber(item.peakParticipants)} اوج حاضرین',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildActionButton(VirtualSessionItem item, bool isToggling) {
    if (item.isLive) {
      return SizedBox(
        height: 42,
        child: FilledButton.icon(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CitizenLiveSessionPage(sessionId: item.id),
              ),
            );
            if (mounted) {
              _loadFeed();
              _loadMine();
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.videocam_rounded, size: 18),
          label: const Text(
            'ورود به جلسه',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    if (item.isScheduled) {
      if (item.remindedByMe) {
        return SizedBox(
          height: 42,
          child: OutlinedButton.icon(
            onPressed: isToggling ? null : () => _toggleReminder(item),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: isToggling
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(Icons.notifications_active_rounded, size: 18),
            label: const Text(
              'لغو یادآوری',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }

      return SizedBox(
        height: 42,
        child: FilledButton.tonalIcon(
          onPressed: isToggling ? null : () => _toggleReminder(item),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            foregroundColor: AppColors.primaryDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: isToggling
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryDark,
                  ),
                )
              : const Icon(Icons.notifications_none_rounded, size: 18),
          label: const Text(
            'یادآوری به من',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    return SizedBox(
      height: 42,
      child: OutlinedButton.icon(
        onPressed: () => _openDetail(item),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.visibility_outlined, size: 18),
        label: const Text(
          'مشاهده جزئیات',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  static String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'))?.toLocal();
    if (dt == null) return raw;
    final date = JalaliDates.format(dt);
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$date - ساعت ${toPersianDigits('$hour:$minute')}';
  }
}

/// نقطه قرمز ضربان‌دار برای نشان دادن وضعیت زنده (Live).
class _PulsingRedDot extends StatefulWidget {
  const _PulsingRedDot();

  @override
  State<_PulsingRedDot> createState() => _PulsingRedDotState();
}

class _PulsingRedDotState extends State<_PulsingRedDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.25).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _opacityAnimation = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Color(0xFFDC2626),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
