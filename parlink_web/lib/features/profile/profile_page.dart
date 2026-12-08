import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';

/// پروفایل — مشاهده و ویرایش اطلاعات پایه (نام، ایمیل، درباره من).
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _bioController = TextEditingController();

  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _saving = false;
  bool _editing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient().get('/api/profile');
      final profile = data['profile'] as Map<String, dynamic>? ?? const {};
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _firstNameController.text = profile['firstName']?.toString() ?? '';
        _lastNameController.text = profile['lastName']?.toString() ?? '';
        _emailController.text = profile['email']?.toString() ?? '';
        _bioController.text = profile['bio']?.toString() ?? '';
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
        _error = 'بارگذاری پروفایل ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty) {
      _toast('نام و نام خانوادگی الزامی است.');
      return;
    }
    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'cityId': _profile?['cityId'] ?? 0,
        if (_emailController.text.trim().isNotEmpty)
          'email': _emailController.text.trim(),
        if (_bioController.text.trim().isNotEmpty) 'bio': _bioController.text.trim(),
      };
      final data = await ApiClient().put('/api/profile', body: body);
      final profile = data['profile'] as Map<String, dynamic>? ?? const {};
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _editing = false;
        _saving = false;
      });
      _toast('پروفایل ذخیره شد.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(e.message);
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('ذخیره پروفایل ناموفق بود.');
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
          ],
        ),
      );
    }
    final p = _profile!;
    final fullName = p['fullName']?.toString() ?? '';
    final phone = p['phoneNumber']?.toString() ?? '';
    final city = p['cityName']?.toString() ?? '';
    final province = p['province']?.toString() ?? '';
    final completion = (p['profileCompletionPercentage'] as num?)?.toInt() ?? 0;
    final missing = (p['missingProfileFields'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    final avatar = p['avatarUrl']?.toString();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                      backgroundImage: (avatar != null && avatar.isNotEmpty)
                          ? NetworkImage(avatar)
                          : null,
                      child: (avatar == null || avatar.isEmpty)
                          ? const Icon(
                              Icons.person_rounded,
                              size: 32,
                              color: AppColors.primaryDark,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fullName.isEmpty
                                ? '${p['firstName']} ${p['lastName']}'.trim()
                                : fullName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (phone.isNotEmpty) toPersianDigits(phone),
                              if (province.isNotEmpty || city.isNotEmpty)
                                [province, city].where((s) => s.isNotEmpty).join(' · '),
                            ].where((s) => s.isNotEmpty).join(' — '),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (_editing)
                      OutlinedButton(
                        onPressed: () => setState(() => _editing = false),
                        child: const Text('انصراف'),
                      )
                    else
                      FilledButton.tonal(
                        onPressed: () => setState(() => _editing = true),
                        child: const Text('ویرایش'),
                      ),
                  ],
                ),
                if (completion < 100 && missing.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: completion / 100,
                      minHeight: 7,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'تکمیل پروفایل: ${toPersianNumber(completion)}٪ — موارد باقی‌مانده: ${missing.join('، ')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_editing) ...[
                  _readRow('نام', p['firstName']?.toString() ?? ''),
                  _readRow('نام خانوادگی', p['lastName']?.toString() ?? ''),
                  if ((p['email']?.toString() ?? '').isNotEmpty)
                    _readRow('ایمیل', p['email'].toString()),
                  if ((p['bio']?.toString() ?? '').isNotEmpty)
                    _readRow('درباره من', p['bio'].toString()),
                ] else ...[
                  TextField(
                    controller: _firstNameController,
                    decoration: const InputDecoration(labelText: 'نام'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _lastNameController,
                    decoration: const InputDecoration(labelText: 'نام خانوادگی'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'ایمیل (اختیاری)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'درباره من (اختیاری)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('ذخیره پروفایل'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _readRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.6,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}