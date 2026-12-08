import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/permissions/media_permissions.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/auth/presentation/widgets/province_city_pickers.dart';
import 'package:parlink/features/profile/data/profile_repository.dart';
import 'package:parlink/features/profile/domain/models/user_profile.dart';
import 'package:parlink/features/profile/presentation/pages/link_phone_page.dart';
import 'package:parlink/features/profile/presentation/widgets/phone_required_banner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _profileRepo = ProfileRepository();
  final _picker = ImagePicker();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();

  CityOption? _selectedCity;
  int? _initialProvinceId;
  int? _initialCityId;
  String? _gender;
  int? _birthYear;
  String? _phoneNumber;
  String? _avatarUrl;
  Uint8List? _pendingAvatarBytes;
  String? _bio;
  int _completion = 0;

  bool _loading = true;
  bool _saving = false;
  bool _uploadingAvatar = false;
  double _uploadProgress = 0;

  static const _genderOptions = <(String, String)>[
    ('male', 'مرد'),
    ('female', 'زن'),
    ('other', 'ترجیح می‌دهم نگویم'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await _profileRepo.fetchProfile();
      if (!mounted) return;

      final birth = profile.birthDate != null
          ? DateTime.tryParse(profile.birthDate!)
          : null;
      final birthJalali =
          birth != null ? Jalali.fromDateTime(birth) : null;

      setState(() {
        _firstNameController.text = profile.firstName;
        _lastNameController.text = profile.lastName;
        _displayNameController.text = profile.firstName.isNotEmpty
            ? profile.firstName
            : profile.fullName;
        _emailController.text = profile.email ?? '';
        _phoneNumber = profile.phoneNumber;
        _avatarUrl = profile.avatarUrl;
        _gender = profile.gender;
        _birthYear = birthJalali?.year;
        _bio = profile.bio;
        _completion = profile.profileCompletionPercentage;
        _initialProvinceId = profile.provinceId;
        _initialCityId = profile.cityId;
        _selectedCity = profile.cityId != null
            ? CityOption(
                id: profile.cityId!,
                name: profile.cityName ?? '',
                provinceId: profile.provinceId ?? 0,
                province: profile.province ?? '',
                electoralDistrict: profile.electoralDistrict,
              )
            : null;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError(error.message);
    } on Object catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError('بارگذاری پروفایل ناموفق بود.');
    }
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final permission = await MediaPermissions.ensureFor(source);
    if (!mounted) return;

    switch (permission) {
      case MediaPermissionResult.permanentlyDenied:
        _showPermissionSettingsDialog(source);
        return;
      case MediaPermissionResult.denied:
        _showError(
          source == ImageSource.camera
              ? 'دسترسی به دوربین داده نشد.'
              : 'دسترسی به گالری داده نشد.',
        );
        return;
      case MediaPermissionResult.granted:
        break;
    }

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _pendingAvatarBytes = bytes;
        _uploadingAvatar = true;
        _uploadProgress = 0;
      });

      final filename = picked.name.isNotEmpty ? picked.name : 'avatar.jpg';
      var lastPercent = -1;
      final profile = await _profileRepo.uploadAvatar(
        bytes: bytes,
        filename: filename,
        onProgress: (sent, total) {
          if (total <= 0 || !mounted) return;
          final percent = ((sent / total) * 100).floor().clamp(0, 99);
          if (percent == lastPercent) return;
          lastPercent = percent;
          setState(() => _uploadProgress = percent / 100);
        },
      );
      if (!mounted) return;
      setState(() {
        _avatarUrl = profile.avatarUrl;
        _pendingAvatarBytes = null;
        _completion = profile.profileCompletionPercentage;
        _uploadingAvatar = false;
        _uploadProgress = 1;
      });
    } on PlatformException catch (_) {
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _uploadProgress = 0;
      });
      _showError(
        source == ImageSource.camera
            ? 'دسترسی به دوربین داده نشد.'
            : 'دسترسی به گالری داده نشد.',
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _uploadProgress = 0;
      });
      _showError(error.message);
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _uploadProgress = 0;
      });
      _showError('آپلود تصویر ناموفق بود.');
    }
  }

  void _showPermissionSettingsDialog(ImageSource source) {
    final label = source == ImageSource.camera ? 'دوربین' : 'گالری';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('دسترسی به $label'),
        content: Text(
          'برای انتخاب تصویر پروفایل، لطفاً دسترسی $label را از تنظیمات دستگاه فعال کنید.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('تنظیمات'),
          ),
        ],
      ),
    );
  }

  void _showAvatarOptions() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('انتخاب از گالری'),
              onTap: () {
                Navigator.pop(context);
                _pickAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('گرفتن عکس'),
              onTap: () {
                Navigator.pop(context);
                _pickAvatar(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBirthYear() async {
    final nowJalali = Jalali.now();
    // سال‌های شمسی از حدود ۱۵ تا ۹۵ سالگی
    final years = List.generate(81, (i) => nowJalali.year - 15 - i);
    final selected = await showModalBottomSheet<int>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'سال تولد (شمسی)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: years.length,
                  itemBuilder: (context, index) {
                    final year = years[index];
                    final active = year == _birthYear;
                    return ListTile(
                      title: Text(
                        toPersianDigits('$year'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w500,
                          color: active
                              ? AppColors.primaryDark
                              : AppColors.textPrimary,
                        ),
                      ),
                      onTap: () => Navigator.pop(context, year),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (selected != null) {
      setState(() => _birthYear = selected);
    }
  }

  Future<void> _pickGender() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'جنسیت',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                ),
              ),
              for (final option in _genderOptions)
                ListTile(
                  title: Text(option.$2, textAlign: TextAlign.center),
                  selected: _gender == option.$1,
                  onTap: () => Navigator.pop(context, option.$1),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (selected != null) {
      setState(() => _gender = selected);
    }
  }

  Future<void> _openLinkPhone({bool isChange = false}) async {
    final linked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LinkPhonePage(isChange: isChange)),
    );
    if (linked == true && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isChange
                ? 'شماره موبایل با موفقیت تغییر کرد.'
                : 'شماره موبایل با موفقیت ثبت شد.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _save() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      _showError('نام و نام خانوادگی الزامی است.');
      return;
    }
    if (_selectedCity == null) {
      _showError('استان و شهر خود را انتخاب کنید.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _profileRepo.updateProfile(
        UserProfileInput(
          firstName: firstName,
          lastName: lastName,
          cityId: _selectedCity!.id,
          email: _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
          gender: _gender,
          birthDate: _birthYear == null
              ? null
              : JalaliDates.toApiDate(Jalali(_birthYear!, 1, 1).toDateTime()),
          bio: (_bio == null || _bio!.trim().isEmpty) ? null : _bio!.trim(),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      _showError(error.message);
    } on Object catch (_) {
      _showError('ذخیره پروفایل ناموفق بود.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String get _genderLabel {
    for (final option in _genderOptions) {
      if (option.$1 == _gender) return option.$2;
    }
    return 'انتخاب کنید';
  }

  String get _birthYearLabel =>
      _birthYear == null ? 'انتخاب کنید' : toPersianDigits('$_birthYear');

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.primaryDark,
        centerTitle: true,
        title: Text(
          'ویرایش پروفایل',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 14),
            child: BrandLogo.light(height: 28),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            identifier: SemanticsIds.editProfileAvatar,
                            label: 'تغییر تصویر نمایه',
                            button: true,
                            child: _AvatarBlock(
                              imageUrl: _avatarUrl,
                              localBytes: _pendingAvatarBytes,
                              uploading: _uploadingAvatar,
                              uploadProgress: _uploadProgress,
                              completion: _completion,
                              onTap: _showAvatarOptions,
                            ),
                          ),
                          if (_phoneNumber == null ||
                              _phoneNumber!.trim().isEmpty) ...[
                            const SizedBox(height: 16),
                            PhoneRequiredBanner(onAddPhone: _openLinkPhone),
                          ],
                          const SizedBox(height: 22),
                          const _SectionTitle('اطلاعات پروفایل'),
                          const SizedBox(height: 10),
                          _LabeledField(
                            semanticsIdentifier:
                                SemanticsIds.editProfileFirstName,
                            label: 'نام',
                            controller: _firstNameController,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 10),
                          _LabeledField(
                            semanticsIdentifier:
                                SemanticsIds.editProfileLastName,
                            label: 'نام خانوادگی',
                            controller: _lastNameController,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 10),
                          _LabeledField(
                            semanticsIdentifier:
                                SemanticsIds.editProfileDisplayName,
                            label: 'نام نمایشی',
                            controller: _displayNameController,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'این نام در گفتگوها نمایش داده می‌شود.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                          ),
                          const SizedBox(height: 22),
                          const _SectionTitle('راه‌های ارتباطی'),
                          const SizedBox(height: 10),
                          if (_phoneNumber != null &&
                              _phoneNumber!.trim().isNotEmpty)
                            _PhoneCard(
                              phone: _phoneNumber!,
                              onChange: () => _openLinkPhone(isChange: true),
                            )
                          else
                            OutlinedButton.icon(
                              onPressed: _openLinkPhone,
                              icon: const Icon(Icons.add_ic_call_rounded),
                              label: const Text('افزودن شماره موبایل'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryDark,
                                side: BorderSide(
                                  color: AppColors.primary.withValues(alpha: 0.35),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          _LabeledField(
                            semanticsIdentifier: SemanticsIds.editProfileEmail,
                            label: 'ایمیل – اختیاری',
                            controller: _emailController,
                            hintText: 'ایمیل را وارد کنید',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                          ),
                          const SizedBox(height: 22),
                          const _SectionTitle('محل سکونت'),
                          const SizedBox(height: 10),
                          ProvinceCityPickers(
                            key: ValueKey(
                              '${_initialProvinceId ?? 0}-${_initialCityId ?? 0}',
                            ),
                            initialProvinceId: _initialProvinceId,
                            initialCityId: _initialCityId,
                            onCityChanged: (city) =>
                                setState(() => _selectedCity = city),
                          ),
                          const SizedBox(height: 22),
                          const _SectionTitle('اطلاعات تکمیلی – اختیاری'),
                          const SizedBox(height: 10),
                          _SelectField(
                            semanticsIdentifier:
                                SemanticsIds.editProfileBirthYear,
                            label: 'سال تولد',
                            value: _birthYearLabel,
                            isPlaceholder: _birthYear == null,
                            onTap: _pickBirthYear,
                          ),
                          const SizedBox(height: 10),
                          _SelectField(
                            semanticsIdentifier: SemanticsIds.editProfileGender,
                            label: 'جنسیت',
                            value: _genderLabel,
                            isPlaceholder: _gender == null,
                            onTap: _pickGender,
                          ),
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FeatureImage(
                                asset: AppAssets.iconShield,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'شماره همراه و ایمیل برای دیگران نمایش داده نمی‌شود.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.textMuted,
                                        height: 1.45,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: AuthPrimaryButton(
                      semanticsIdentifier: SemanticsIds.editProfileSave,
                      label: 'ذخیره تغییرات',
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.textInputAction,
    this.semanticsIdentifier,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.primaryDark, width: 1.6),
          ),
        ),
      ),
    );
  }
}

class _SelectField extends StatelessWidget {
  const _SelectField({
    required this.label,
    required this.value,
    required this.isPlaceholder,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final String label;
  final String value;
  final bool isPlaceholder;
  final VoidCallback onTap;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      label: '$label: $value',
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: isPlaceholder
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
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
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'شماره همراه',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  toPersianDigits(phone),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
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
                child: const Text(
                  'تغییر شماره',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AvatarBlock extends StatelessWidget {
  const _AvatarBlock({
    required this.imageUrl,
    required this.localBytes,
    required this.uploading,
    required this.uploadProgress,
    required this.completion,
    required this.onTap,
  });

  final String? imageUrl;
  final Uint8List? localBytes;
  final bool uploading;
  final double uploadProgress;
  final int completion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ringValue = (completion.clamp(0, 100) / 100).clamp(0.15, 1.0);

    Widget avatarChild;
    if (localBytes != null) {
      avatarChild = ClipOval(
        child: Image.memory(
          localBytes!,
          width: 104,
          height: 104,
          fit: BoxFit.cover,
        ),
      );
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      avatarChild = ClipOval(
        child: AppCachedNetworkImage(
          imageUrl: imageUrl!,
          width: 104,
          height: 104,
          fit: BoxFit.cover,
          errorBuilder: (_, e, st) => const Icon(
            Icons.person_rounded,
            size: 48,
            color: AppColors.primary,
          ),
        ),
      );
    } else {
      avatarChild = const Icon(
        Icons.person_outline_rounded,
        size: 48,
        color: AppColors.primary,
      );
    }

    return Column(
      children: [
        SizedBox(
          width: 124,
          height: 124,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 124,
                height: 124,
                child: CircularProgressIndicator(
                  value: uploading ? uploadProgress : ringValue,
                  strokeWidth: 3.5,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  color: AppColors.primary,
                ),
              ),
              Container(
                width: 108,
                height: 108,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                ),
                clipBehavior: Clip.antiAlias,
                child: Center(child: avatarChild),
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: Material(
                  color: AppColors.primaryDark,
                  shape: const CircleBorder(),
                  elevation: 1,
                  child: InkWell(
                    onTap: uploading ? null : onTap,
                    customBorder: const CircleBorder(),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.photo_camera_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: uploading ? null : onTap,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'تغییر تصویر',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
