import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart';
import 'package:parlink_representatives_web/core/constants/app_info.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/brand_logo.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/feature_image.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/profile/edit_profile_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final nextConfirm = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('تغییر رمز عبور'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'رمز فعلی',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'رمز جدید',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nextConfirm,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'تکرار رمز جدید',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ذخیره'),
            ),
          ],
        );
      },
    );

    final currentValue = current.text;
    final value = next.text.trim();
    final confirmValue = nextConfirm.text.trim();
    current.dispose();
    next.dispose();
    nextConfirm.dispose();

    if (submitted != true || !context.mounted) return;
    if (value.length < 6) {
      showToast(context, 'رمز جدید باید حداقل ۶ کاراکتر باشد.');
      return;
    }
    if (value != confirmValue) {
      showToast(context, 'تکرار رمز جدید مطابقت ندارد.');
      return;
    }

    if (!MockStore.remoteEnabled) {
      showToast(context, 'رمز عبور با موفقیت تغییر کرد.');
      return;
    }

    final result = await RepAuthApi.changePassword(
      currentPassword: currentValue,
      newPassword: value,
    );
    if (!context.mounted) return;
    showToast(
      context,
      result.message ??
          (result.ok ? 'رمز عبور با موفقیت تغییر کرد.' : 'تغییر رمز ناموفق بود.'),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          title: const Center(child: Text('درباره پارلینک')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandLogo.light(height: 64),
              const SizedBox(height: 10),
              Text(
                AppInfo.appNameFa,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                AppInfo.taglineFa,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                AppInfo.versionLabelFa,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                'داده‌های این دستگاه به‌صورت محلی نگهداری می‌شوند و با سرور همگام می‌شوند.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.7,
                    ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {
                  MockStore.instance.clearLocalData();
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('داده‌های محلی پاک شد.'),
                      ),
                    );
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                label: const Text('پاک کردن داده‌های محلی'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('بستن'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final store = MockStore.instance;
    final confirmed = await confirmDialog(
      context,
      title: 'خروج از حساب',
      message: store.isOfficeChief
          ? 'آیا می‌خواهید از حساب مسئول دفتر خارج شوید؟'
          : 'آیا می‌خواهید از حساب نماینده خارج شوید؟',
      confirmLabel: 'خروج',
      destructive: true,
    );
    if (confirmed && context.mounted) {
      store.signOut();
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    store.ensureAppSettingsSynced();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('تنظیمات'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _sectionTitle(context, 'حساب'),
          const SizedBox(height: 8),
          GroupCard(
            child: Column(
              children: [
                ActionTile(
                  asset: ParlinkGlyphs.account,
                  title: 'اطلاعات حساب',
                  subtitle: 'نماینده، حوزه انتخابیه و اطلاعات تماس',
                  onTap: () => _push(context, const EditProfilePage()),
                ),
                ActionTile(
                  asset: ParlinkGlyphs.shield,
                  title: 'تغییر رمز عبور',
                  subtitle: 'به‌روزرسانی رمز ورود به حساب',
                  onTap: () => _changePassword(context),
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'اعلان‌ها'),
          const SizedBox(height: 8),
          GroupCard(
            child: Column(
              children: [
                _ToggleRow(
                  icon: Icons.assignment_outlined,
                  title: 'درخواست‌های مردمی',
                  settingKey: 'notifyOnRequests',
                  notifier: store.notifyOnRequests,
                ),
                _ToggleRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'پیام‌های جدید',
                  settingKey: 'notifyOnMessages',
                  notifier: store.notifyOnMessages,
                ),
                _ToggleRow(
                  icon: Icons.event_rounded,
                  title: 'یادآوری جلسات',
                  settingKey: 'notifyOnSessions',
                  notifier: store.notifyOnSessions,
                ),
                _ToggleRow(
                  icon: Icons.summarize_outlined,
                  title: 'گزارش هفتگی خلاصه',
                  settingKey: 'notifyOnDigest',
                  notifier: store.notifyOnDigest,
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'حریم خصوصی'),
          const SizedBox(height: 8),
          GroupCard(
            child: Column(
              children: [
                _ToggleRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'حالت خصوصی',
                  subtitle: 'نمایش اطلاعات تماس فقط برای شهروندان تأییدشده',
                  settingKey: 'privateMode',
                  notifier: store.privateMode,
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle(context, 'درباره'),
          const SizedBox(height: 8),
          GroupCard(
            child: Column(
              children: [
                ActionTile(
                  icon: Icons.info_outline_rounded,
                  title: 'درباره پارلینک',
                  subtitle: 'نسخه، اطلاعات محصول و بازنشانی نمایش',
                  onTap: () => _showAbout(context),
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GroupCard(
            child: Column(
              children: [
                ActionTile(
                  icon: Icons.logout_rounded,
                  title: 'خروج از حساب',
                  subtitle: 'پایان نشست فعلی روی این دستگاه',
                  destructive: true,
                  showDivider: false,
                  onTap: () => _logout(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.settingKey,
    required this.notifier,
    this.subtitle,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String settingKey;
  final String? subtitle;
  final ValueNotifier<bool> notifier;
  final bool showDivider;

  Future<void> _set(BuildContext context, bool value) async {
    final ok = await MockStore.instance.setAppSetting(settingKey, value);
    if (!context.mounted) return;
    if (!ok) {
      showToast(context, 'ذخیره تنظیمات ناموفق بود. دوباره تلاش کنید.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListenableBuilder(
          listenable: notifier,
          builder: (context, _) {
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _set(context, !notifier.value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          icon,
                          size: 21,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.5,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Switch(
                        value: notifier.value,
                        onChanged: (value) => _set(context, value),
                        activeTrackColor: AppColors.primary,
                        activeThumbColor: Colors.white,
                        inactiveTrackColor: AppColors.border,
                        inactiveThumbColor: AppColors.surface,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        if (showDivider)
          const Divider(height: 1, indent: 68, color: AppColors.divider),
      ],
    );
  }
}
