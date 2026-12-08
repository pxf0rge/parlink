import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink_representatives/core/api/rep_auth_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/profile/change_phone_page.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _officeController = TextEditingController();
  final _bioController = TextEditingController();
  bool _saving = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final rep = MockStore.instance.representative;
    _nameController.text = rep.fullName;
    _emailController.text = rep.email;
    _officeController.text = rep.officeAddress;
    _bioController.text = rep.bio;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _officeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _changeAvatar() async {
    if (_uploadingAvatar) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingAvatar = true);
    final store = MockStore.instance;
    if (!MockStore.remoteEnabled) {
      store.setAvatarUrl(picked.path);
      if (mounted) {
        setState(() => _uploadingAvatar = false);
        _toast('تصویر پروفایل به‌صورت محلی به‌روز شد.');
      }
      return;
    }

    final result = await RepAuthApi.uploadAvatar(File(picked.path));
    if (!mounted) return;
    setState(() => _uploadingAvatar = false);
    if (!result.ok) {
      _toast(result.message ?? 'آپلود تصویر ناموفق بود.');
      return;
    }
    store.setAvatarUrl(result.avatarUrl);
    _toast('تصویر پروفایل به‌روز شد.');
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('نام و نام خانوادگی را وارد کنید.');
      return;
    }
    setState(() => _saving = true);

    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final firstName = parts.isEmpty ? name : parts.first;
    final lastName = parts.length <= 1 ? firstName : parts.sublist(1).join(' ');
    final email = _emailController.text.trim();
    final bio = _bioController.text.trim();
    final office = _officeController.text.trim();

    final store = MockStore.instance;
    var remoteOk = false;
    if (MockStore.remoteEnabled) {
      final result = await RepAuthApi.updateProfile(
        firstName: firstName,
        lastName: lastName,
        email: email,
        bio: bio,
        cityId: store.cityId,
      );
      remoteOk = result.ok;
      if (!result.ok && mounted) {
        _toast(result.message ?? 'ذخیره روی سرور ناموفق بود.');
      }
      if (result.user != null) {
        store.signIn(
          role: store.sessionRole,
          phone: result.user!.phone,
          fullName: result.user!.fullName,
          avatarUrl: result.user!.avatarUrl,
          electoralDistrict: result.user!.electoralDistrict,
          representationPeriod: result.user!.representationPeriod,
          province: result.user!.province,
          cityName: result.user!.cityName,
          supervisorFullName: result.user!.supervisorFullName,
          email: result.user!.email ?? email,
          bio: result.user!.bio ?? bio,
          cityId: result.user!.cityId ?? store.cityId,
        );
      }
    }

    if (!MockStore.remoteEnabled || remoteOk) {
      final rep = store.representative;
      store.updateRepresentative(
        rep.copyWith(
          fullName: name,
          email: email,
          officeAddress: office,
          bio: bio,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (remoteOk || !MockStore.remoteEnabled) {
      _toast('اطلاعات ذخیره شد.');
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _changePhone() async {
    final confirmed = await confirmDialog(
      context,
      title: 'تغییر شماره تماس',
      message:
          'برای تغییر شماره، کد تأیید به شماره جدید ارسال می‌شود. ادامه می‌دهید؟',
      confirmLabel: 'ادامه',
    );
    if (!confirmed || !mounted) return;

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ChangePhonePage()),
    );
    if (changed == true && mounted) setState(() {});
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('ویرایش پروفایل'),
      ),
      body: ListenableBuilder(
        listenable: MockStore.instance,
        builder: (context, _) {
          final rep = MockStore.instance.representative;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      ParlAvatar(
                        initials: rep.initials,
                        imageUrl: rep.avatarUrl,
                        size: 96,
                        tintIndex: 0,
                        ring: true,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        rep.district.isEmpty
                            ? 'نماینده مردم'
                            : 'نماینده مردم ${rep.district}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _uploadingAvatar ? null : _changeAvatar,
                        icon: _uploadingAvatar
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text(
                          _uploadingAvatar ? 'در حال آپلود…' : 'تغییر تصویر',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _fieldLabel('نام و نام خانوادگی'),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: _field('مثلاً: دکتر محمد احمدی'),
                ),
                const SizedBox(height: 16),
                _fieldLabel('شماره همراه'),
                const SizedBox(height: 8),
                _PhoneCard(
                  phone: rep.phone,
                  onChange: _changePhone,
                ),
                const SizedBox(height: 16),
                _fieldLabel('ایمیل'),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: _field('example@parlink.ir'),
                ),
                const SizedBox(height: 16),
                _fieldLabel('آدرس دفتر ارتباط مردمی'),
                const SizedBox(height: 8),
                TextField(
                  controller: _officeController,
                  textInputAction: TextInputAction.next,
                  decoration: _field('آدرس دفتر'),
                ),
                const SizedBox(height: 16),
                _fieldLabel('درباره'),
                const SizedBox(height: 8),
                TextField(
                  controller: _bioController,
                  minLines: 4,
                  maxLines: 7,
                  maxLength: 400,
                  decoration: _field('زندگینامه کوتاه و سوابق…'),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'برای تغییر شماره تماس، تأیید با کد یکبارمصرف لازم است.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _saving ? 'در حال ذخیره…' : 'ذخیره تغییرات',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }

  InputDecoration _field(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

class _PhoneCard extends StatelessWidget {
  const _PhoneCard({required this.phone, required this.onChange});

  final String phone;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              phone.isEmpty ? 'ثبت نشده' : toPersianDigits(phone),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (phone.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: AppColors.primaryDark,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'تأیید شده',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            width: 1,
            height: 22,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: AppColors.border,
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              phone.isEmpty ? 'افزودن' : 'تغییر شماره',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
