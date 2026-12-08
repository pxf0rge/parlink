import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/meetings/presentation/my_meetings_page.dart';
import 'package:parlink_web/features/notifications/presentation/notification_settings_page.dart';
import 'package:parlink_web/features/suggestions/presentation/my_suggestions_tracking_page.dart';
import 'package:parlink_web/features/virtual_session/virtual_sessions_page.dart';

class NotificationsWebPage extends StatefulWidget {
  const NotificationsWebPage({super.key});

  @override
  State<NotificationsWebPage> createState() => _NotificationsWebPageState();
}

class _NotificationsWebPageState extends State<NotificationsWebPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;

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
      final res = await ApiClient().get('/api/notifications');
      if (!mounted) return;
      final list = (res['notifications'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      setState(() {
        _notifications = list;
        _unreadCount = (res['unreadCount'] as num?)?.toInt() ?? 0;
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
        _error = 'بارگذاری اعلان‌ها ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _markRead(int id) async {
    try {
      await ApiClient().post('/api/notifications/$id/read');
      setState(() {
        final idx = _notifications.indexWhere((n) => n['id'] == id);
        if (idx != -1) {
          _notifications[idx]['read'] = true;
          if (_unreadCount > 0) _unreadCount--;
        }
      });
    } catch (_) {}
  }

  Future<void> _markAllRead() async {
    try {
      await ApiClient().post('/api/notifications/read-all');
      setState(() {
        for (final n in _notifications) {
          n['read'] = true;
        }
        _unreadCount = 0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('همه اعلان‌ها به‌عنوان خوانده‌شده علامت‌گذاری شدند.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در علامت‌گذاری اعلان‌ها.')),
        );
      }
    }
  }

  void _handleDeepLink(Map<String, dynamic> n) {
    final cat = (n['category']?.toString() ?? '').toLowerCase();
    final refKind = (n['refKind']?.toString() ?? n['ref_kind']?.toString() ?? '').toLowerCase();

    if (refKind == 'virtual_session' || cat == 'sessions' || cat == 'virtual_session') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const VirtualSessionsPage()),
      );
    } else if (refKind == 'suggestion' || cat == 'suggestions' || cat == 'requests') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MySuggestionsTrackingWebPage()),
      );
    } else if (refKind == 'meeting' || cat == 'meetings' || refKind == 'contact') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const MyMeetingsPage()),
      );
    }
  }

  IconData _iconForCategory(String? cat) => switch (cat) {
        'sessions' || 'virtual_session' => Icons.videocam_rounded,
        'requests' || 'suggestions' => Icons.lightbulb_outline_rounded,
        'laws' => Icons.menu_book_rounded,
        'meetings' || 'meeting' => Icons.calendar_month_rounded,
        _ => Icons.notifications_active_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('صندوق اعلان‌ها'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            if (_unreadCount > 0)
              TextButton.icon(
                onPressed: _markAllRead,
                icon: const Icon(Icons.done_all_rounded, size: 18, color: AppColors.primary),
                label: const Text('خواندن همه', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            IconButton(
              icon: const Icon(Icons.tune_rounded, color: AppColors.textPrimary),
              tooltip: 'تنظیمات اعلان‌ها',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationSettingsWebPage()),
                );
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(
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
                      )
                    : _notifications.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.notifications_off_outlined, size: 48, color: AppColors.primary),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'اعلان جدیدی وجود ندارد',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'پیام‌ها و اطلاعیه‌های جدید در اینجا به اطلاع شما خواهد رسید.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                              itemCount: _notifications.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final n = _notifications[index];
                                final id = (n['id'] as num?)?.toInt() ?? 0;
                                final isRead = n['read'] == true;
                                final title = n['title']?.toString() ?? 'اعلان';
                                final body = n['body']?.toString() ?? '';
                                final category = n['category']?.toString();
                                final timeLabel = n['timeLabel']?.toString() ?? n['createdAt']?.toString() ?? '';

                                return Material(
                                  color: isRead ? AppColors.surface : AppColors.backgroundAccent.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      if (!isRead && id > 0) _markRead(id);
                                      _handleDeepLink(n);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: (isRead ? AppColors.border : AppColors.primary).withValues(alpha: 0.15),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              _iconForCategory(category),
                                              color: isRead ? AppColors.textSecondary : AppColors.primary,
                                              size: 22,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        title,
                                                        style: TextStyle(
                                                          fontSize: 14.5,
                                                          fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                                                          color: isRead ? AppColors.textPrimary : AppColors.primaryDark,
                                                        ),
                                                      ),
                                                    ),
                                                    if (!isRead)
                                                      Container(
                                                        width: 8,
                                                        height: 8,
                                                        decoration: const BoxDecoration(
                                                          color: AppColors.primary,
                                                          shape: BoxShape.circle,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                if (body.isNotEmpty) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    body,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: AppColors.textSecondary,
                                                      height: 1.45,
                                                    ),
                                                  ),
                                                ],
                                                if (timeLabel.isNotEmpty) ...[
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    toPersianDigits(timeLabel),
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ),
      ),
    );
  }
}
