import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/status_chip.dart';
import 'package:parlink_representatives/domain/enums.dart';
import 'package:parlink_representatives/domain/models/app_notification.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/activities/activity_detail_page.dart';
import 'package:parlink_representatives/presentation/contact_requests/rep_contact_request_detail_page.dart';
import 'package:parlink_representatives/presentation/media_requests/media_requests_page.dart';
import 'package:parlink_representatives/presentation/messages/conversation_page.dart';
import 'package:parlink_representatives/presentation/people/request_detail_page.dart';
import 'package:parlink_representatives/presentation/people/suggestion_detail_page.dart';
import 'package:parlink_representatives/presentation/promises/promise_detail_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  NotificationCategory? _category;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    MockStore.instance.ensureNotificationsSynced();
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  Future<void> _open(AppNotification notification) async {
    await MockStore.instance.markNotificationRead(notification.id);
    if (!mounted) return;
    final page = _targetPage(notification);
    if (page != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    }
  }

  Widget? _targetPage(AppNotification notification) {
    final store = MockStore.instance;
    final id = notification.refId;
    switch (notification.refKind) {
      case 'request':
        return store.requestById(id) == null
            ? null
            : RequestDetailPage(requestId: id);
      case 'suggestion':
        return store.suggestionById(id) == null
            ? null
            : SuggestionDetailPage(suggestionId: id);
      case 'conversation':
        // سرور citizenUserId می‌فرستد؛ در استور با پیشوند oc- نگه داشته می‌شود.
        final chatId = id.startsWith('oc-') ? id : 'oc-$id';
        return store.conversationById(chatId) == null
            ? null
            : ConversationPage(conversationId: chatId);
      case 'contact':
        return RepContactRequestDetailPage(requestId: id);
      case 'media':
        return const MediaRequestsPage();
      case 'support':
        return null; // پشتیبانی در صندوق مردم — فعلاً لیست کلی
      case 'activity':
        return store.activityById(id) == null
            ? null
            : ActivityDetailPage(activityId: id);
      case 'promise':
        return store.promiseById(id) == null
            ? null
            : PromiseDetailPage(promiseId: id);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('اعلان‌ها'),
        actions: [
          TextButton.icon(
            onPressed: store.unreadNotificationCount == 0
                ? null
                : () async {
                    await store.markAllNotificationsRead();
                    if (!context.mounted) return;
                    showToast(context, 'همه اعلان‌ها خوانده شد.');
                  },
            icon: const Icon(Icons.done_all_rounded, size: 17),
            label: const Text('خواندن همه'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!_ready) {
            return const Center(child: CircularProgressIndicator());
          }
          final notifications = (_category == null
                  ? store.notifications
                  : store.notifications
                      .where((n) => n.category == _category)
                      .toList());

          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: NotificationCategory.values.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final isAll = index == 0;
                    final category = isAll
                        ? null
                        : NotificationCategory.values[index - 1];
                    final isActive = category == _category;
                    final label = category?.label ?? 'همه';
                    return Material(
                      color: isActive ? AppColors.primary : AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.border.withValues(alpha: 0.8),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _category = category),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: notifications.isEmpty
                    ? const EmptyState(
                        icon: Icons.notifications_off_outlined,
                        title: 'اعلانی وجود ندارد',
                        subtitle: 'در این بخش اعلانی ثبت نشده است.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final notification = notifications[index];
                          return _NotificationCard(
                            notification: notification,
                            onTap: () => _open(notification),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

({IconData icon, Color color, Color bg}) _notificationStyle(
  NotificationCategory category,
) {
  return switch (category) {
    NotificationCategory.citizens => (
        icon: Icons.assignment_outlined,
        color: AppColors.primaryDark,
        bg: AppColors.primary.withValues(alpha: 0.1),
      ),
    NotificationCategory.messages => (
        icon: Icons.chat_bubble_outline_rounded,
        color: const Color(0xFF1B6FC2),
        bg: AppColors.secondary.withValues(alpha: 0.1),
      ),
    NotificationCategory.sessions => (
        icon: Icons.event_rounded,
        color: const Color(0xFF7A4FB8),
        bg: AppColors.softTints[4],
      ),
    NotificationCategory.activities => (
        icon: Icons.flag_outlined,
        color: const Color(0xFF2E7D4F),
        bg: AppColors.successSoft,
      ),
    NotificationCategory.system => (
        icon: Icons.settings_outlined,
        color: AppColors.textSecondary,
        bg: const Color(0xFFEFF2F3),
      ),
  };
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _notificationStyle(notification.category);
    final unread = !notification.read;

    return Material(
      color: unread
          ? Colors.white
          : AppColors.surface.withValues(alpha: 0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: unread
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: style.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight:
                                      unread ? FontWeight.w800 : FontWeight.w700,
                                  color: unread
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: unread
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            height: 1.6,
                            fontSize: 12.5,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        CategoryChip(label: notification.category.label),
                        const Spacer(),
                        Text(
                          notification.timeLabel,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: unread
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                                fontSize: 10.5,
                                fontWeight:
                                    unread ? FontWeight.w700 : FontWeight.w500,
                              ),
                        ),
                      ],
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
}
