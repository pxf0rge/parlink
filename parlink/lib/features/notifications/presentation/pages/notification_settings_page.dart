import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/notifications/data/notifications_store.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  @override
  void initState() {
    super.initState();
    NotificationsStore.instance.loadSettings();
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
        title: const Text('تنظیمات اعلان'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                'مشخص کنید برای کدام رویدادها اعلان درون‌برنامه‌ای دریافت کنید.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _ToggleCard(
                icon: Icons.assignment_outlined,
                title: 'پیگیری درخواست‌ها',
                subtitle: 'تغییر وضعیت ارتباط، درخواست مردمی و حمایتی',
                value: store.notifyOnRequests,
                onChanged: (v) => store.setSetting('notifyOnRequests', v),
              ),
              const SizedBox(height: 10),
              _ToggleCard(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'پیام‌های دفتر نماینده',
                subtitle: 'پیام جدید در گفتگو با دفتر',
                value: store.notifyOnMessages,
                onChanged: (v) => store.setSetting('notifyOnMessages', v),
              ),
              const SizedBox(height: 10),
              _ToggleCard(
                icon: Icons.event_rounded,
                title: 'یادآوری جلسات',
                subtitle: 'جلسات و زمان‌بندی‌های مرتبط',
                value: store.settings['notifyOnSessions'] ?? true,
                onChanged: (v) => store.setSetting('notifyOnSessions', v),
              ),
              const SizedBox(height: 10),
              _ToggleCard(
                icon: Icons.summarize_outlined,
                title: 'خلاصه هفتگی',
                subtitle: 'گزارش خلاصه فعالیت‌ها',
                value: store.settings['notifyOnDigest'] ?? false,
                onChanged: (v) => store.setSetting('notifyOnDigest', v),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryDark),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
