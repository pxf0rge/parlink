import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';

class NotificationSettingsWebPage extends StatefulWidget {
  const NotificationSettingsWebPage({super.key});

  @override
  State<NotificationSettingsWebPage> createState() =>
      _NotificationSettingsWebPageState();
}

class _NotificationSettingsWebPageState
    extends State<NotificationSettingsWebPage> {
  bool _loading = true;
  String? _error;

  Map<String, bool> _settings = {
    'notifyOnRequests': true,
    'notifyOnMessages': true,
    'notifyOnSessions': true,
    'notifyOnDigest': false,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient().get('/api/app-settings');
      final raw = res['settings'];
      if (raw is Map) {
        setState(() {
          _settings = {
            'notifyOnRequests': raw['notifyOnRequests'] == true,
            'notifyOnMessages': raw['notifyOnMessages'] == true,
            'notifyOnSessions': raw['notifyOnSessions'] == true,
            'notifyOnDigest': raw['notifyOnDigest'] == true,
          };
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری تنظیمات اعلان.';
        _loading = false;
      });
    }
  }

  Future<void> _updateSetting(String key, bool value) async {
    final previous = _settings[key] ?? false;
    setState(() {
      _settings[key] = value;
    });

    try {
      await ApiClient().patch(
        '/api/app-settings',
        body: {key: value},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تنظیمات با موفقیت ذخیره شد.'),
          duration: Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Revert on error
      setState(() {
        _settings[key] = previous;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در ذخیره تنظیمات روی سرور.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('تنظیمات اعلان‌ها'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadSettings,
                              child: const Text('تلاش مجدد'),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.primaryDark,
                                  size: 24,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'در این بخش مشخص کنید مایل به دریافت اعلان در کدام دسته‌بندی‌ها هستید. تغییرات بلافاصله روی حساب کاربری شما ذخیره می‌شود.',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13.5,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          _ToggleItemCard(
                            icon: Icons.assignment_outlined,
                            title: 'پیگیری درخواست‌ها و پیشنهادها',
                            subtitle:
                                'تغییر وضعیت پیگیری، حمایت‌های مردمی، و پاسخ‌های ثبت‌شده',
                            value: _settings['notifyOnRequests'] ?? true,
                            onChanged: (v) =>
                                _updateSetting('notifyOnRequests', v),
                          ),
                          const SizedBox(height: 12),
                          _ToggleItemCard(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'پیام‌ها و پاسخ‌های دفتر نماینده',
                            subtitle:
                                'اعلان دریافت پاسخ یا پیام جدید از سوی نمایندگان و دفاتر',
                            value: _settings['notifyOnMessages'] ?? true,
                            onChanged: (v) =>
                                _updateSetting('notifyOnMessages', v),
                          ),
                          const SizedBox(height: 12),
                          _ToggleItemCard(
                            icon: Icons.videocam_outlined,
                            title: 'جلسات مجازی و پخش زنده',
                            subtitle:
                                'شروع پخش زنده، یادآوری جلسات، و دعوت‌نامه‌های گفتگو',
                            value: _settings['notifyOnSessions'] ?? true,
                            onChanged: (v) =>
                                _updateSetting('notifyOnSessions', v),
                          ),
                          const SizedBox(height: 12),
                          _ToggleItemCard(
                            icon: Icons.summarize_outlined,
                            title: 'خلاصه و گزارش هفتگی',
                            subtitle:
                                'گزارش خلاصه فعالیت‌های مدنی، مصوبات جدید و دستاوردها',
                            value: _settings['notifyOnDigest'] ?? false,
                            onChanged: (v) =>
                                _updateSetting('notifyOnDigest', v),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}

class _ToggleItemCard extends StatelessWidget {
  const _ToggleItemCard({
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
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primaryDark, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}
