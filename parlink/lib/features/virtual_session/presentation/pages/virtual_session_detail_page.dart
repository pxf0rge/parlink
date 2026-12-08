import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/virtual_session/data/virtual_sessions_repository.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_model.dart';
import 'package:parlink/features/virtual_session/presentation/pages/citizen_live_session_page.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_video_player_page.dart';

/// صفحه جزئیات جلسه مجازی برای شهروند با قابلیت عضویت، خروج و یادآوری.
class VirtualSessionDetailPage extends StatefulWidget {
  const VirtualSessionDetailPage({required this.sessionId, super.key});

  final int sessionId;

  @override
  State<VirtualSessionDetailPage> createState() =>
      _VirtualSessionDetailPageState();
}

class _VirtualSessionDetailPageState extends State<VirtualSessionDetailPage> {
  final _repository = VirtualSessionsRepository();

  bool _loading = true;
  String? _error;
  VirtualSessionItem? _session;
  bool _actionLoading = false;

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
      final item = await _repository.fetchSession(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _session = item;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در دریافت اطلاعات جلسه.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleReminder() async {
    final session = _session;
    if (session == null || _actionLoading) return;

    setState(() => _actionLoading = true);
    try {
      final res = await _repository.toggleReminder(session.id);
      if (!mounted) return;
      setState(() {
        _session = session.copyWith(remindedByMe: res);
        _actionLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res ? 'یادآوری این جلسه ثبت شد.' : 'یادآوری لغو شد.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _actionLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در تغییر وضعیت یادآوری.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleJoin() async {
    final session = _session;
    if (session == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CitizenLiveSessionPage(sessionId: session.id),
      ),
    );
    if (mounted) {
      _load();
    }
  }

  Future<void> _handleLeave() async {
    final session = _session;
    if (session == null || _actionLoading) return;

    setState(() => _actionLoading = true);
    try {
      await _repository.leave(session.id);
      if (!mounted) return;
      setState(() {
        _session = session.copyWith(
          joinedByMe: false,
          liveParticipants: (session.liveParticipants - 1).clamp(0, 999999),
        );
        _actionLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('از جلسه خارج شدید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _actionLoading = false);
    }
  }

  String _formatDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'زمان مشخص نشده';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return toPersianDigits(raw);
    final jalali = JalaliDates.format(parsed.toLocal());
    final hour = parsed.toLocal().hour.toString().padLeft(2, '0');
    final minute = parsed.toLocal().minute.toString().padLeft(2, '0');
    return '$jalali، ساعت ${toPersianDigits('$hour:$minute')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_session?.title ?? 'جزئیات جلسه مجازی'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildContent(textTheme),
    );
  }

  Widget _buildContent(TextTheme textTheme) {
    final s = _session!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    backgroundImage: appCachedImageProvider(s.repAvatar),
                    child: s.repAvatar == null || s.repAvatar!.isEmpty
                        ? Text(
                            s.repName.isNotEmpty ? s.repName.characters.first : 'ن',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.repName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (s.electoralDistrict != null &&
                            s.electoralDistrict!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'نماینده مردم ${s.electoralDistrict!}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildStatusChip(s),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              Text(
                s.title,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              if (s.description != null && s.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  s.description!.trim(),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _infoRow(
                icon: Icons.calendar_today_rounded,
                label: 'زمان برگزاری',
                value: _formatDateTime(s.scheduledAt),
              ),
              const Divider(height: 20),
              _infoRow(
                icon: Icons.people_outline_rounded,
                label: s.isLive ? 'حاضران آنلاین' : 'سقف ظرفیت',
                value: s.isLive
                    ? '${toPersianNumber(s.liveParticipants)} نفر'
                    : s.maxParticipants != null
                        ? '${toPersianNumber(s.maxParticipants!)} نفر'
                        : 'نامحدود',
              ),
              if (s.isEnded) ...[
                const Divider(height: 20),
                _infoRow(
                  icon: Icons.show_chart_rounded,
                  label: 'بیشترین حاضران همزمان',
                  value: '${toPersianNumber(s.peakParticipants)} نفر',
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 20),

        if (s.isLive) ...[
          if (!s.joinedByMe) ...[
            FilledButton.icon(
              onPressed: _actionLoading ? null : _handleJoin,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text(
                'ورود به پخش زنده جلسه',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ] else ...[
            OutlinedButton.icon(
              onPressed: _actionLoading ? null : _handleLeave,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.exit_to_app_rounded, size: 20),
              label: const Text(
                'خروج از جلسه زنده',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ] else if (s.isScheduled) ...[
          FilledButton.icon(
            onPressed: _actionLoading ? null : _toggleReminder,
            style: FilledButton.styleFrom(
              backgroundColor:
                  s.remindedByMe ? AppColors.primaryDark : AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: Icon(
              s.remindedByMe
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              size: 20,
            ),
            label: Text(
              s.remindedByMe ? 'لغو یادآوری این جلسه' : 'یادآوری قبل از شروع جلسه',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ] else if (s.isEnded) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline_rounded,
                    color: AppColors.textSecondary, size: 20),
                SizedBox(width: 8),
                Text(
                  'این جلسه با موفقیت برگزار شده و به پایان رسیده است.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (s.recordingUrl != null && s.recordingUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RepVideoPlayerPage(
                      videoUrl: s.recordingUrl!,
                      title: s.title,
                      caption: s.description,
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.play_circle_fill_rounded, size: 22),
              label: const Text(
                'مشاهده ویدیوی ضبط‌شده جلسه',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ],
    );
  }


  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(VirtualSessionItem session) {
    if (session.isLive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, color: Colors.red, size: 8),
            SizedBox(width: 6),
            Text(
              'در حال پخش',
              style: TextStyle(
                color: Colors.red,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final color = session.isScheduled
        ? AppColors.primary
        : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        session.statusLabel,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
