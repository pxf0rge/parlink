import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/home/data/home_repository.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';

class FeedPreferencesSheet extends StatefulWidget {
  const FeedPreferencesSheet({required this.initial, super.key});

  final FeedPreferences initial;

  @override
  State<FeedPreferencesSheet> createState() => _FeedPreferencesSheetState();
}

class _FeedPreferencesSheetState extends State<FeedPreferencesSheet> {
  final _repo = HomeRepository();
  late bool _sessions;
  late bool _laws;
  late bool _repActivity;
  late bool _hotSuggestions;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _sessions = widget.initial.showSessions;
    _laws = widget.initial.showLaws;
    _repActivity = widget.initial.showRepActivity;
    _hotSuggestions = widget.initial.showHotSuggestions;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final prefs = await _repo.updatePreferences(
        FeedPreferences(
          showSessions: _sessions,
          showLaws: _laws,
          showRepActivity: _repActivity,
          showHotSuggestions: _hotSuggestions,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(prefs);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'تنظیمات خبرهای خانه',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'نوع به‌روزرسانی‌های مدنی که در خانه می‌بینید را انتخاب کنید.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _sessions,
              onChanged: (v) => setState(() => _sessions = v),
              title: const Text('جلسات و رویدادهای مجلس'),
            ),
            SwitchListTile(
              value: _laws,
              onChanged: (v) => setState(() => _laws = v),
              title: const Text('قوانین و مصوبات جدید'),
            ),
            SwitchListTile(
              value: _repActivity,
              onChanged: (v) => setState(() => _repActivity = v),
              title: const Text('فعالیت نمایندگان'),
            ),
            SwitchListTile(
              value: _hotSuggestions,
              onChanged: (v) => setState(() => _hotSuggestions = v),
              title: const Text('پیشنهادهای داغ'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }
}
