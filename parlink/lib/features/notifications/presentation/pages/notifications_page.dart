import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/contact_requests/presentation/pages/contact_request_detail_page.dart';
import 'package:parlink/features/media/presentation/pages/media_hub_page.dart';
import 'package:parlink/features/notifications/data/notifications_store.dart';
import 'package:parlink/features/notifications/domain/app_notification_item.dart';
import 'package:parlink/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_post_detail_page.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_video_player_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_section_pages.dart';
import 'package:parlink/features/suggestions/presentation/pages/my_suggestions_tracking_page.dart';
import 'package:parlink/features/support/presentation/pages/my_support_requests_page.dart';
import 'package:parlink/features/tracking/presentation/pages/tracking_hub_page.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_session_detail_page.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_sessions_feed_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String? _category;

  @override
  void initState() {
    super.initState();
    NotificationsStore.instance.refresh();
  }

  bool _isVideoNotification(AppNotificationItem n) {
    if (n.refKind == 'video' || n.refKind == 'live') return true;
    return n.refKind == 'post' &&
        (n.title.contains('ویدیوی جدید') || n.title.contains('پخش زنده جدید'));
  }

  Future<void> _open(AppNotificationItem n) async {
    await NotificationsStore.instance.markRead(n.id);
    if (!mounted) return;
    if (_isVideoNotification(n)) {
      final postId = int.tryParse(n.refId);
      if (postId != null) {
        await _openRepVideoNotification(postId);
        return;
      }
    }
    final page = _targetPage(n);
    if (page != null) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    }
  }

  Future<void> _openRepVideoNotification(int postId) async {
    try {
      final detail = await RepresentativesRepository().fetchPostDetail(postId);
      if (!mounted) return;
      final url = (detail.post.mediaUrl ?? '').trim();
      if (url.isNotEmpty && int.tryParse(url) == null) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RepVideoPlayerPage(
              videoUrl: url,
              title: detail.post.title ?? 'ویدیو',
              caption: detail.post.body,
            ),
          ),
        );
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RepPostDetailPage(
            postId: postId,
            initialPost: detail.post,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RepPostDetailPage(postId: postId)),
      );
    }
  }

  Widget? _targetPage(AppNotificationItem n) {
    final id = n.refId;
    switch (n.refKind) {
      case 'contact':
        if (id.isEmpty) return const TrackingHubPage();
        return ContactRequestDetailPage(requestId: id);
      case 'request':
        return const TrackingHubPage();
      case 'conversation':
        final repId = int.tryParse(id);
        if (repId == null) return null;
        return RepresentativeOfficeChatPage(
          representativeId: repId,
          representativeName: 'دفتر نماینده',
        );
      case 'suggestion':
        return const MySuggestionsTrackingPage();
      case 'support':
        return const MySupportRequestsPage();
      case 'media':
      case 'media_org':
        return const MediaHubPage();
      case 'post':
      case 'video':
      case 'live':
        final postId = int.tryParse(id);
        if (postId == null) return null;
        return RepPostDetailPage(postId: postId);
      case 'virtual_session':
        var sessionId = int.tryParse(id);
        if (sessionId == null && id.contains(':')) {
          sessionId = int.tryParse(id.split(':').last);
        }
        if (sessionId == null) return const VirtualSessionsFeedPage();
        return VirtualSessionDetailPage(sessionId: sessionId);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = NotificationsStore.instance;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('اعلان‌ها'),
        actions: [
          IconButton(
            tooltip: 'تنظیمات اعلان',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationSettingsPage(),
                ),
              );
            },
            icon: const Icon(Icons.tune_rounded),
          ),
          TextButton(
            onPressed: store.unreadCount == 0
                ? null
                : () async {
                    await store.markAllRead();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('همه اعلان‌ها خوانده شد.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
            child: const Text('خواندن همه'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.loading && !store.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = _category == null
              ? store.items
              : store.items.where((n) => n.category == _category).toList();

          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _Chip(
                      label: 'همه',
                      selected: _category == null,
                      onTap: () => setState(() => _category = null),
                    ),
                    _Chip(
                      label: 'پیگیری‌ها',
                      selected: _category == 'citizens',
                      onTap: () => setState(() => _category = 'citizens'),
                    ),
                    _Chip(
                      label: 'پیام‌ها',
                      selected: _category == 'messages',
                      onTap: () => setState(() => _category = 'messages'),
                    ),
                    _Chip(
                      label: 'فعالیت‌ها',
                      selected: _category == 'activities',
                      onTap: () => setState(() => _category = 'activities'),
                    ),
                    _Chip(
                      label: 'سیستم',
                      selected: _category == 'system',
                      onTap: () => setState(() => _category = 'system'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => store.refresh(),
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 80),
                            Icon(
                              ParlinkIcons.notification,
                              size: 48,
                              color: AppColors.textMuted.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                'اعلانی نیست',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final n = items[i];
                            return Material(
                              color: n.read
                                  ? AppColors.surface
                                  : AppColors.primary.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _open(n),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          _iconFor(n),
                                          color: AppColors.primaryDark,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    n.title,
                                                    style: textTheme.titleSmall
                                                        ?.copyWith(
                                                      fontWeight: n.read
                                                          ? FontWeight.w600
                                                          : FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                if (!n.read)
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: AppColors.primary,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              n.body,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                color: AppColors.textSecondary,
                                                height: 1.45,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              '${n.categoryLabel} · ${n.timeLabel}',
                                              style:
                                                  textTheme.labelSmall?.copyWith(
                                                color: AppColors.textMuted,
                                              ),
                                            ),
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
            ],
          );
        },
      ),
    );
  }

  IconData _iconFor(AppNotificationItem n) {
    if (_isVideoNotification(n)) {
      return n.refKind == 'live' || n.title.contains('پخش زنده جدید')
          ? Icons.sensors_rounded
          : ParlinkIcons.video;
    }
    return switch (n.refKind) {
      'conversation' => Icons.chat_bubble_outline_rounded,
      'suggestion' => Icons.lightbulb_outline_rounded,
      'support' => Icons.volunteer_activism_outlined,
      'media' || 'media_org' => Icons.newspaper_outlined,
      'post' => Icons.article_outlined,
      'contact' || 'request' => Icons.assignment_outlined,
      'virtual_session' => ParlinkIcons.video,
      _ => ParlinkIcons.notification,
    };
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: selected ? AppColors.primaryDark : AppColors.textSecondary,
          fontSize: 12.5,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        backgroundColor: AppColors.surface,
      ),
    );
  }
}
