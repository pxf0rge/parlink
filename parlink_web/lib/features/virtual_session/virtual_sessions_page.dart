import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/virtual_session/citizen_live_session_page.dart';
import 'package:parlink_web/features/virtual_session/virtual_session_models.dart';
import 'package:parlink_web/features/virtual_session/virtual_sessions_repository.dart';

/// تب‌های جلسات مجازی شهروندان
enum VirtualSessionTab {
  feed('جلسات حوزه', Icons.location_city_rounded),
  mine('جلسات من', Icons.bookmark_added_rounded);

  const VirtualSessionTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// صفحه جامع جلسات مجازی شهروندان در نسخه وب
class VirtualSessionsPage extends StatefulWidget {
  const VirtualSessionsPage({super.key});

  @override
  State<VirtualSessionsPage> createState() => _VirtualSessionsPageState();
}

class _VirtualSessionsPageState extends State<VirtualSessionsPage> {
  final VirtualSessionsRepository _repository = VirtualSessionsRepository();

  VirtualSessionTab _currentTab = VirtualSessionTab.feed;
  List<VirtualSessionItem> _feedSessions = const [];
  List<VirtualSessionItem> _mineSessions = const [];

  bool _loading = true;
  String? _error;
  final Set<int> _actionLoadingIds = <int>{};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_currentTab == VirtualSessionTab.feed) {
        final list = await _repository.fetchFeed();
        if (!mounted) return;
        setState(() {
          _feedSessions = list;
          _loading = false;
        });
      } else {
        final list = await _repository.fetchMine();
        if (!mounted) return;
        setState(() {
          _mineSessions = list;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'برقراری ارتباط با سرور با خطا مواجه شد.';
        _loading = false;
      });
    }
  }

  void _switchTab(VirtualSessionTab tab) {
    if (_currentTab == tab) return;
    setState(() {
      _currentTab = tab;
    });
    _loadData();
  }

  List<VirtualSessionItem> get _currentList =>
      _currentTab == VirtualSessionTab.feed ? _feedSessions : _mineSessions;

  String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'زمان نامشخص';
    final dt = parseServerDate(raw)?.toLocal();
    if (dt == null) return toPersianDigits(raw);
    final date = jalaliDate(dt);
    final time =
        '${toPersianDigits(dt.hour.toString().padLeft(2, '0'))}:${toPersianDigits(dt.minute.toString().padLeft(2, '0'))}';
    return '$date ساعت $time';
  }

  Future<void> _handleToggleReminder(VirtualSessionItem session) async {
    final id = session.id;
    if (_actionLoadingIds.contains(id)) return;

    setState(() => _actionLoadingIds.add(id));

    try {
      final newStatus = await _repository.toggleReminder(id);
      if (!mounted) return;

      // به‌روزرسانی محلی در هر دو لیست
      void updateInList(List<VirtualSessionItem> list, void Function(List<VirtualSessionItem>) update) {
        final idx = list.indexWhere((s) => s.id == id);
        if (idx != -1) {
          final updated = List<VirtualSessionItem>.from(list);
          updated[idx] = updated[idx].copyWith(remindedByMe: newStatus);
          update(updated);
        }
      }

      setState(() {
        updateInList(_feedSessions, (l) => _feedSessions = l);
        updateInList(_mineSessions, (l) => _mineSessions = l);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus
                ? 'یادآوری جلسه «${session.title}» تنظیم شد.'
                : 'یادآوری جلسه «${session.title}» لغو شد.',
          ),
          backgroundColor: newStatus ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در تغییر وضعیت یادآوری جلسه.')),
      );
    } finally {
      if (mounted) {
        setState(() => _actionLoadingIds.remove(id));
      }
    }
  }

  Future<void> _handleJoinSession(VirtualSessionItem session) async {
    final id = session.id;
    if (_actionLoadingIds.contains(id)) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CitizenLiveSessionPage(sessionId: session.id),
      ),
    );
    if (mounted) {
      _loadData();
    }
  }

  void _showSessionDetails(VirtualSessionItem session) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _SessionDetailDialog(
        session: session,
        formattedDate: _formatDateTime(session.scheduledAt ?? session.startedAt ?? session.createdAt),
        onToggleReminder: () {
          Navigator.of(ctx).pop();
          _handleToggleReminder(session);
        },
        onJoin: () {
          Navigator.of(ctx).pop();
          _handleJoinSession(session);
        },
      ),
    );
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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
            tooltip: 'بازگشت',
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.of(context).pushReplacementNamed('/home');
              }
            },
          ),
          title: const Text(
            'جلسه‌های مجازی',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primaryDark),
              tooltip: 'تازه‌سازی',
              onPressed: _loadData,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              children: [
                _buildSegmentedTabs(),
                Expanded(
                  child: _buildBody(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: VirtualSessionTab.values.map((tab) {
          final isSelected = _currentTab == tab;
          return Expanded(
            child: InkWell(
              onTap: () => _switchTab(tab),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      tab.icon,
                      size: 18,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              'در حال بارگذاری جلسات مجازی...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.moduleRose.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.moduleRose,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('تلاش دوباره'),
              ),
            ],
          ),
        ),
      );
    }

    final items = _currentList;
    if (items.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          final isActionLoading = _actionLoadingIds.contains(item.id);
          return _SessionCard(
            item: item,
            formattedDate: _formatDateTime(item.scheduledAt ?? item.startedAt ?? item.createdAt),
            isActionLoading: isActionLoading,
            onTap: () => _showSessionDetails(item),
            onJoin: () => _handleJoinSession(item),
            onToggleReminder: () => _handleToggleReminder(item),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final isFeed = _currentTab == VirtualSessionTab.feed;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryLight.withValues(alpha: 0.3)),
              ),
              child: Icon(
                isFeed ? Icons.video_camera_front_outlined : Icons.bookmark_border_rounded,
                size: 42,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isFeed ? 'جلسه فعالی در حوزه شما یافت نشد' : 'هنوز جلسه‌ای نشان نکرده‌اید',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFeed
                  ? 'جلسات زنده و زمان‌بندی‌شده نماینده حوزه انتخابیه شما در این بخش اطلاع‌رسانی می‌شوند.'
                  : 'جلساتی که برای آن‌ها یادآوری تنظیم کرده‌اید یا در آن‌ها شرکت نموده‌اید در این لیست قرار می‌گیرند.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('بررسی مجدد'),
            ),
          ],
        ),
      ),
    );
  }
}

/// کارت نمایش یک جلسه مجازی
class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.item,
    required this.formattedDate,
    required this.isActionLoading,
    required this.onTap,
    required this.onJoin,
    required this.onToggleReminder,
  });

  final VirtualSessionItem item;
  final String formattedDate;
  final bool isActionLoading;
  final VoidCallback onTap;
  final VoidCallback onJoin;
  final VoidCallback onToggleReminder;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isLive ? AppColors.moduleRose.withValues(alpha: 0.5) : AppColors.border,
          width: item.isLive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // سطر بالا: مشخصات نماینده + نشان وضعیت
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildAvatar(item.repAvatar, item.repName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.repName.isNotEmpty ? item.repName : 'نماینده مجلس',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (item.electoralDistrict != null &&
                              item.electoralDistrict!.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  item.electoralDistrict!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    _StatusBadge(status: item.status),
                  ],
                ),
                const SizedBox(height: 14),

                // عنوان جلسه
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),

                // توضیحات مختصر
                if (item.description != null && item.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // ردیف اطلاعات متا (زمان و بینندگان)
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (item.isLive) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.visibility_outlined,
                            size: 15,
                            color: AppColors.moduleRose,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${toPersianNumber(item.liveParticipants)} نفر آنلاین',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.moduleRose,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ] else if (item.isEnded && item.totalParticipants > 0) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${toPersianNumber(item.totalParticipants)} شرکت‌کننده',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ] else if (item.maxParticipants != null && item.maxParticipants! > 0) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.group_outlined,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'ظرفیت: ${toPersianNumber(item.maxParticipants!)} نفر',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 14),

                // دکمه اقدام اصلی (CTA)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildCtaButton(context),
                    TextButton.icon(
                      onPressed: onTap,
                      icon: const Icon(Icons.info_outline_rounded, size: 16),
                      label: const Text('مشاهده جزئیات'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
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

  Widget _buildAvatar(String? avatarUrl, String name) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: avatarUrl != null && avatarUrl.isNotEmpty
          ? Image.network(
              avatarUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _avatarFallback(name),
            )
          : _avatarFallback(name),
    );
  }

  Widget _avatarFallback(String name) {
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : 'ن';
    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  Widget _buildCtaButton(BuildContext context) {
    if (isActionLoading) {
      return const SizedBox(
        width: 130,
        height: 38,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
          ),
        ),
      );
    }

    if (item.isLive) {
      return FilledButton.icon(
        onPressed: onJoin,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.moduleRose,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.videocam_rounded, size: 18),
        label: const Text(
          'ورود به جلسه',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
      );
    }

    if (item.isScheduled) {
      final reminded = item.remindedByMe;
      return OutlinedButton.icon(
        onPressed: onToggleReminder,
        style: OutlinedButton.styleFrom(
          foregroundColor: reminded ? AppColors.primaryDark : AppColors.textPrimary,
          backgroundColor: reminded ? AppColors.backgroundAccent : Colors.transparent,
          side: BorderSide(
            color: reminded ? AppColors.primary : AppColors.border,
            width: reminded ? 1.4 : 1.0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(
          reminded ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
          size: 18,
          color: reminded ? AppColors.primary : AppColors.textSecondary,
        ),
        label: Text(
          reminded ? 'یادآوری فعال است' : 'تنظیم یادآوری',
          style: TextStyle(
            fontWeight: reminded ? FontWeight.w800 : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      );
    }

    if (item.isEnded && item.recordingUrl != null && item.recordingUrl!.isNotEmpty) {
      return OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
        label: const Text('مشاهده ویدیو', style: TextStyle(fontSize: 13)),
      );
    }

    return const SizedBox.shrink();
  }
}

/// نشان وضعیت جلسه (Live با پالس، زمان‌بندی‌شده، پایان‌یافته)
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    if (status == 'live') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.moduleRose.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.moduleRose.withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LivePulseIndicator(),
            SizedBox(width: 6),
            Text(
              'در حال پخش',
              style: TextStyle(
                color: AppColors.moduleRose,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    if (status == 'scheduled') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.moduleGreen.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.moduleGreen.withValues(alpha: 0.4)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 12, color: AppColors.moduleGreen),
            SizedBox(width: 5),
            Text(
              'زمان‌بندی‌شده',
              style: TextStyle(
                color: AppColors.moduleGreen,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    if (status == 'ended') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 12, color: AppColors.textMuted),
            SizedBox(width: 5),
            Text(
              'پایان‌یافته',
              style: TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status == 'cancelled' ? 'لغو‌شده' : status,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// اندیکاتور ضربان‌دار نشان زنده
class _LivePulseIndicator extends StatefulWidget {
  const _LivePulseIndicator();

  @override
  State<_LivePulseIndicator> createState() => _LivePulseIndicatorState();
}

class _LivePulseIndicatorState extends State<_LivePulseIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.moduleRose.withValues(alpha: _animation.value),
            boxShadow: [
              BoxShadow(
                color: AppColors.moduleRose.withValues(alpha: 0.6 * _animation.value),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// پنجره جزئیات کامل جلسه مجازی
class _SessionDetailDialog extends StatelessWidget {
  const _SessionDetailDialog({
    required this.session,
    required this.formattedDate,
    required this.onToggleReminder,
    required this.onJoin,
  });

  final VirtualSessionItem session;
  final String formattedDate;
  final VoidCallback onToggleReminder;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // سربرگ: عنوان دیالوگ + ضربدر بستن
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'جزئیات جلسه مجازی',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        tooltip: 'بستن',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // نماینده و وضعیت
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.backgroundAccent,
                        child: Text(
                          session.repName.isNotEmpty ? session.repName.characters.first : 'ن',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.repName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (session.electoralDistrict != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'حوزه انتخابیه: ${session.electoralDistrict!}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      _StatusBadge(status: session.status),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: AppColors.divider),
                  const SizedBox(height: 16),

                  // عنوان جلسه
                  Text(
                    session.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),

                  // توضیحات کامل
                  if (session.description != null && session.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SelectableText(
                      session.description!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // جدول ویژگی‌ها و آمار
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _infoRow(
                          icon: Icons.access_time_rounded,
                          label: 'زمان برگزاری',
                          value: formattedDate,
                        ),
                        if (session.isLive) ...[
                          const Divider(height: 18, color: AppColors.divider),
                          _infoRow(
                            icon: Icons.visibility_outlined,
                            label: 'بینندگان زنده',
                            value: '${toPersianNumber(session.liveParticipants)} نفر',
                            highlightColor: AppColors.moduleRose,
                          ),
                        ],
                        if (session.maxParticipants != null && session.maxParticipants! > 0) ...[
                          const Divider(height: 18, color: AppColors.divider),
                          _infoRow(
                            icon: Icons.groups_outlined,
                            label: 'حداکثر ظرفیت',
                            value: '${toPersianNumber(session.maxParticipants!)} نفر',
                          ),
                        ],
                        if (session.peakParticipants > 0) ...[
                          const Divider(height: 18, color: AppColors.divider),
                          _infoRow(
                            icon: Icons.trending_up_rounded,
                            label: 'بیشترین بیننده هم‌زمان',
                            value: '${toPersianNumber(session.peakParticipants)} نفر',
                          ),
                        ],
                        if (session.totalParticipants > 0) ...[
                          const Divider(height: 18, color: AppColors.divider),
                          _infoRow(
                            icon: Icons.people_outline_rounded,
                            label: 'مجموع شرکت‌کنندگان',
                            value: '${toPersianNumber(session.totalParticipants)} نفر',
                          ),
                        ],
                        if (session.recordingUrl != null && session.recordingUrl!.isNotEmpty) ...[
                          const Divider(height: 18, color: AppColors.divider),
                          _infoRow(
                            icon: Icons.video_file_outlined,
                            label: 'لینک بازپخش',
                            value: session.recordingUrl!,
                            isLink: true,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // دکمه‌های پایین دیالوگ
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('بستن'),
                      ),
                      const SizedBox(width: 8),
                      if (session.isLive) ...[
                        FilledButton.icon(
                          onPressed: onJoin,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.moduleRose,
                          ),
                          icon: const Icon(Icons.videocam_rounded, size: 18),
                          label: const Text('ورود به جلسه زنده'),
                        ),
                      ] else if (session.isScheduled) ...[
                        FilledButton.tonalIcon(
                          onPressed: onToggleReminder,
                          icon: Icon(
                            session.remindedByMe
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_none_rounded,
                            size: 18,
                          ),
                          label: Text(
                            session.remindedByMe ? 'لغو یادآوری' : 'تنظیم یادآوری',
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? highlightColor,
    bool isLink = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: highlightColor ?? AppColors.textMuted),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isLink
                  ? AppColors.secondary
                  : (highlightColor ?? AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}

/// پنجره پخش زنده جلسه برای شهروند (Live Viewer Dialog)
class _LiveViewerDialog extends StatefulWidget {
  const _LiveViewerDialog({
    required this.session,
    required this.connection,
    required this.onLeave,
  });

  final VirtualSessionItem session;
  final Map<String, dynamic> connection;
  final Future<void> Function() onLeave;

  @override
  State<_LiveViewerDialog> createState() => _LiveViewerDialogState();
}

class _LiveViewerDialogState extends State<_LiveViewerDialog> {
  bool _muted = false;
  bool _leaving = false;
  final TextEditingController _questionController = TextEditingController();
  final List<String> _sentQuestions = [];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _handleLeave() async {
    setState(() => _leaving = true);
    await widget.onLeave();
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('از جلسه خارج شدید.')),
    );
  }

  void _sendQuestion() {
    final text = _questionController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _sentQuestions.add(text);
      _questionController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('پرسش شما برای نماینده ارسال شد.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomName = widget.connection['room']?.toString() ?? 'room-${widget.session.id}';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860, maxHeight: 720),
          child: Column(
            children: [
              // نوار بالای پنجره پخش
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.divider)),
                ),
                child: Row(
                  children: [
                    const _LivePulseIndicator(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.session.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'نماینده: ${widget.session.repName} • اتاق: $roomName',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'خروج',
                      onPressed: _leaving ? null : _handleLeave,
                    ),
                  ],
                ),
              ),

              // محتوای اصلی: پخش ویدیو و چت/پرسش
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 640;
                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(flex: 3, child: _buildVideoPlayerArea()),
                          Container(width: 1, color: AppColors.divider),
                          Expanded(flex: 2, child: _buildInteractionPanel()),
                        ],
                      );
                    }
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(height: 260, child: _buildVideoPlayerArea()),
                          Container(height: 1, color: AppColors.divider),
                          SizedBox(height: 320, child: _buildInteractionPanel()),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // نوار پایین دیالوگ
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                  border: Border(top: BorderSide(color: AppColors.divider)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.security_rounded, size: 14, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text(
                          'اتصال زنده SFU رمزنگاری‌شده',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: _leaving ? null : _handleLeave,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.moduleRose,
                      ),
                      icon: _leaving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.logout_rounded, size: 16),
                      label: const Text('خروج از جلسه'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoPlayerArea() {
    return Container(
      color: const Color(0xFF0F172A),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // تصویر و موج صوتی شبیه‌سازی پخش زنده
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primaryLight, width: 3),
                  color: const Color(0xFF1E293B),
                ),
                child: Center(
                  child: Text(
                    widget.session.repName.isNotEmpty
                        ? widget.session.repName.characters.first
                        : 'ن',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.session.repName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'پخش تصویر و صدای زنده نماینده',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),

          // برچسب زنده در بالای کادر ویدیو
          Positioned(
            top: 14,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.moduleRose,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fiber_manual_record, color: Colors.white, size: 10),
                  SizedBox(width: 4),
                  Text(
                    'پخش زنده',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // تعداد افراد آنلاین
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.remove_red_eye_outlined, color: Colors.white, size: 13),
                  const SizedBox(width: 5),
                  Text(
                    '${toPersianNumber(widget.session.liveParticipants)} نفر',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // نوار کنترل ویدیو در پایین کادر
          Positioned(
            bottom: 12,
            right: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    tooltip: _muted ? 'فعال‌سازی صدا' : 'قطع صدا',
                    onPressed: () => setState(() => _muted = !_muted),
                  ),
                  const Row(
                    children: [
                      Icon(Icons.hd_outlined, color: Colors.white70, size: 18),
                      SizedBox(width: 6),
                      Text(
                        '1080p زنده',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionPanel() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.question_answer_outlined, size: 18, color: AppColors.primaryDark),
              SizedBox(width: 8),
              Text(
                'پرسش از نماینده',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'می‌توانید سوالات و نکات خود را مستقیماً برای نماینده ارسال کنید.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),

          // لیست سوالات ارسالی کاربر در این نشست
          Expanded(
            child: _sentQuestions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 32,
                          color: AppColors.textMuted.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'هنوز سوالی مطرح نکرده‌اید',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: _sentQuestions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundAccent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primaryLight.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.person_pin_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _sentQuestions[index],
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          const SizedBox(height: 10),

          // فیلد ارسال پرسش
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionController,
                  decoration: const InputDecoration(
                    hintText: 'پرسش خود را بنویسید...',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _sendQuestion(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sendQuestion,
                icon: const Icon(Icons.send_rounded, size: 18),
                tooltip: 'ارسال',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
