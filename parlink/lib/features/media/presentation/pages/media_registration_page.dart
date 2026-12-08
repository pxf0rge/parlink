import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/constants/iran_locations.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_status_page.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';

/// فرم «ثبت‌نام رسانه» — ارسال به سرور برای بررسی تیم پارلینک.
class MediaRegistrationPage extends StatefulWidget {
  const MediaRegistrationPage({this.initialRegistration, super.key});

  final MediaRegistration? initialRegistration;

  @override
  State<MediaRegistrationPage> createState() => _MediaRegistrationPageState();
}

class _MediaRegistrationPageState extends State<MediaRegistrationPage> {
  final _authRepo = AuthRepository();

  final _name = TextEditingController();
  final _manager = TextEditingController();
  final _province = TextEditingController(text: 'خراسان جنوبی');
  final _city = TextEditingController(text: 'بیرجند');
  final _licenseNumber = TextEditingController();
  final _issuer = TextEditingController(text: 'هیئت نظارت بر مطبوعات');
  final _description = TextEditingController();

  String? _selectedProvince = 'خراسان جنوبی';
  String? _selectedCity = 'بیرجند';
  List<ProvinceOption> _apiProvinces = [];
  List<CityOption> _apiCities = [];
  bool _loadingLocations = false;

  MediaType _type = MediaType.newsAgency;
  String? _expiryLabel;
  String _licenseDocLabel = '';
  int _logoColorIndex = 0;
  File? _logoFile;
  File? _licenseFile;
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final init = widget.initialRegistration;
    if (init != null) {
      final org = init.organization;
      _name.text = org.name;
      _manager.text = org.managerName;
      _selectedProvince = org.province.isNotEmpty ? org.province : 'خراسان جنوبی';
      _selectedCity = org.city.isNotEmpty ? org.city : 'بیرجند';
      _licenseNumber.text = org.licenseNumber;
      _issuer.text = org.licenseIssuer.isNotEmpty
          ? org.licenseIssuer
          : 'هیئت نظارت بر مطبوعات';
      _expiryLabel =
          org.licenseExpiryLabel.isNotEmpty ? org.licenseExpiryLabel : null;
      _description.text = org.description;
      _type = org.type;
      _logoColorIndex = org.logoColorIndex;
      _licenseDocLabel = init.licenseDocumentLabel;
    }
    _province.text = _selectedProvince ?? '';
    _city.text = _selectedCity ?? '';
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() => _loadingLocations = true);
    try {
      final provinces = await _authRepo.fetchProvinces();
      if (!mounted) return;
      setState(() => _apiProvinces = provinces);

      // Preload cities for initial province
      final matchedProv = provinces.where((p) => p.name == _selectedProvince).firstOrNull;
      if (matchedProv != null) {
        final cities = await _authRepo.fetchCities(provinceId: matchedProv.id);
        if (!mounted) return;
        setState(() {
          _apiCities = cities;
        });
      }
    } catch (_) {
      // Fallback to IranLocations will be used
    } finally {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  List<String> get _availableProvinces {
    if (_apiProvinces.isNotEmpty) {
      final names = _apiProvinces.map((p) => p.name).toList();
      for (final p in IranLocations.provinces) {
        if (!names.contains(p)) names.add(p);
      }
      return names;
    }
    return IranLocations.provinces;
  }

  List<String> get _availableCities {
    if (_selectedProvince == null) return const [];
    if (_apiCities.isNotEmpty && _apiProvinces.any((p) => p.name == _selectedProvince)) {
      final names = _apiCities.map((c) => c.name).toList();
      for (final c in IranLocations.citiesOf(_selectedProvince)) {
        if (!names.contains(c)) names.add(c);
      }
      return names;
    }
    return IranLocations.citiesOf(_selectedProvince);
  }

  Future<void> _onProvinceChanged(String? newProvince) async {
    if (newProvince == null) return;
    setState(() {
      _selectedProvince = newProvince;
      _province.text = newProvince;
      _selectedCity = null;
      _city.text = '';
      _apiCities = [];
    });

    final matchedProv = _apiProvinces.where((p) => p.name == newProvince).firstOrNull;
    if (matchedProv != null) {
      try {
        final cities = await _authRepo.fetchCities(provinceId: matchedProv.id);
        if (!mounted) return;
        setState(() {
          _apiCities = cities;
          if (cities.isNotEmpty) {
            _selectedCity = cities.first.name;
            _city.text = cities.first.name;
          }
        });
        return;
      } catch (_) {}
    }

    final localCities = IranLocations.citiesOf(newProvince);
    if (!mounted) return;
    setState(() {
      if (localCities.isNotEmpty) {
        _selectedCity = localCities.first;
        _city.text = localCities.first;
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _manager,
      _province,
      _city,
      _licenseNumber,
      _issuer,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final picked = await JalaliDates.pick(
      context: context,
      helpText: 'تاریخ اعتبار پروانه',
    );
    if (picked == null || !mounted) return;
    setState(() => _expiryLabel = JalaliDates.format(picked));
  }

  Future<void> _pickLicense(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _licenseFile = File(picked.path);
        _licenseDocLabel = picked.name.isNotEmpty
            ? picked.name
            : 'license_${DateTime.now().millisecondsSinceEpoch}.jpg';
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در انتخاب تصویر پروانه.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showLicensePickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'بارگذاری تصویر پروانه رسانه',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text('انتخاب از گالری تصاویر'),
                subtitle: const Text('انتخاب عکس یا تصویر اسکن‌شده پروانه'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLicense(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text('عکس با دوربین'),
                subtitle: const Text('عکسبرداری فوری از سند پروانه'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLicense(ImageSource.camera);
                },
              ),
              if (_licenseFile != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: const Text('حذف تصویر پروانه', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _licenseFile = null;
                      _licenseDocLabel = '';
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickLogo(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _logoFile = File(picked.path));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در انتخاب تصویر لوگو.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showLogoPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'انتخاب لوگوی رسانه',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text('انتخاب از گالری تصاویر'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text('عکس با دوربین'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.camera);
                },
              ),
              if (_logoFile != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: const Text('حذف تصویر لوگو', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _logoFile = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _manager.text.trim().isNotEmpty &&
      _licenseNumber.text.trim().isNotEmpty &&
      _expiryLabel != null &&
      (_selectedProvince ?? '').isNotEmpty &&
      (_selectedCity ?? '').isNotEmpty;

  void _submit() {
    if (!_valid) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'لطفاً نام رسانه، مسئول، استان، شهر، شماره پروانه و تاریخ اعتبار را کامل کنید.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    final provinceVal = (_selectedProvince ?? _province.text).trim();
    final cityVal = (_selectedCity ?? _city.text).trim();

    final registration = MediaStore.instance.registerMedia(
      name: _name.text.trim(),
      type: _type,
      managerName: _manager.text.trim(),
      province: provinceVal.isEmpty ? '—' : provinceVal,
      city: cityVal.isEmpty ? '—' : cityVal,
      licenseNumber: _licenseNumber.text.trim(),
      licenseIssuer: _issuer.text.trim().isEmpty
          ? '—'
          : _issuer.text.trim(),
      licenseExpiryLabel: _expiryLabel!,
      submittedDateLabel: JalaliDates.format(DateTime.now()),
      licenseDocumentLabel: _licenseDocLabel.isEmpty
          ? 'پروانه-فعالیت.pdf'
          : _licenseDocLabel,
      logoColorIndex: _logoColorIndex,
      logoUrl: _logoFile?.path,
      logoFile: _logoFile,
      licenseFile: _licenseFile,
      description: _description.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => MediaRegistrationStatusPage(
          registration: registration,
        ),
      ),
    );
  }

  InputDecorationTheme _dropdownInputTheme() {
    return InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }

  InputDecoration _field({String? hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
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
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isEditing = widget.initialRegistration != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: isEditing ? 'ویرایش و ارسال مجدد مدارک' : 'ثبت‌نام رسانه',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (isEditing &&
              widget.initialRegistration!.status ==
                  MediaVerificationStatus.rejected) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF87171), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cancel_rounded,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'علت رد درخواست قبلی شما:',
                        style: textTheme.titleSmall?.copyWith(
                          color: const Color(0xFFB91C1C),
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      widget.initialRegistration!.statusNote.isNotEmpty
                          ? widget.initialRegistration!.statusNote
                          : 'توضیحی توسط ناظر سیستم ثبت نشده است.',
                      style: textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF7F1D1D),
                        fontWeight: FontWeight.w700,
                        height: 1.6,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'لطفاً با توجه به علت فوق، اطلاعات و مدارک خود را در فرم زیر ویرایش کرده و مجدداً ارسال نمایید.',
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF991B1B),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isEditing &&
              widget.initialRegistration!.status ==
                  MediaVerificationStatus.needsChanges) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFBBF24), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEF3C7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit_note_rounded,
                          color: Color(0xFFD97706),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'موارد نیازمند اصلاح در مدارک قبلی:',
                        style: textTheme.titleSmall?.copyWith(
                          color: const Color(0xFFB45309),
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      widget.initialRegistration!.statusNote.isNotEmpty
                          ? widget.initialRegistration!.statusNote
                          : 'نواقص مدارک نیازمند رفع می‌باشد.',
                      style: textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF78350F),
                        fontWeight: FontWeight.w700,
                        height: 1.6,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SurfaceCard(
            padding: const EdgeInsets.all(14),
            radius: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AccentIconBox(
                  icon: ParlinkIcons.shield,
                  color: AppColors.moduleRose,
                  size: 42,
                  iconSize: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اطلاعات و مدارک رسانه توسط تیم پارلینک بررسی می‌شود. '
                    'پس از تأیید، حساب شما با تیک آبی در فهرست رسانه‌ها نمایش داده می‌شود.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.7,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('نام رسانه'),
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: _field(hint: 'مثلاً: خبرگزاری نمونه'),
          ),
          const SizedBox(height: 14),
          _SectionLabel('نوع رسانه'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in MediaType.values)
                _TypePill(
                  label: type.label,
                  selected: type == _type,
                  onTap: () => setState(() => _type = type),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionLabel('نام مسئول رسانه'),
          TextField(
            controller: _manager,
            textInputAction: TextInputAction.next,
            decoration: _field(hint: 'نام و نام خانوادگی مسئول'),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('استان'),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) => DropdownMenu<String>(
                        width: constraints.maxWidth,
                        enableFilter: true,
                        requestFocusOnTap: true,
                        leadingIcon: const Icon(
                          Icons.map_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                        hintText: 'انتخاب استان',
                        initialSelection: _selectedProvince,
                        trailingIcon: _loadingLocations
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : null,
                        onSelected: _onProvinceChanged,
                        inputDecorationTheme: _dropdownInputTheme(),
                        menuHeight: 320,
                        dropdownMenuEntries: _availableProvinces.map((prov) {
                          return DropdownMenuEntry<String>(
                            value: prov,
                            label: prov,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionLabel('شهر'),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) => DropdownMenu<String>(
                        key: ValueKey('${_selectedProvince}_${_availableCities.length}'),
                        width: constraints.maxWidth,
                        enableFilter: true,
                        requestFocusOnTap: true,
                        leadingIcon: const Icon(
                          Icons.location_city_outlined,
                          size: 19,
                          color: AppColors.primary,
                        ),
                        hintText: 'انتخاب شهر',
                        initialSelection: _selectedCity,
                        enabled: _selectedProvince != null && _availableCities.isNotEmpty,
                        onSelected: (city) {
                          if (city != null) {
                            setState(() {
                              _selectedCity = city;
                              _city.text = city;
                            });
                          }
                        },
                        inputDecorationTheme: _dropdownInputTheme(),
                        menuHeight: 320,
                        dropdownMenuEntries: _availableCities.map((city) {
                          return DropdownMenuEntry<String>(
                            value: city,
                            label: city,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionLabel('شماره پروانه فعالیت'),
          TextField(
            controller: _licenseNumber,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: _field(hint: 'شماره پروانه'),
          ),
          const SizedBox(height: 14),
          _SectionLabel('مرجع صادرکننده پروانه'),
          TextField(
            controller: _issuer,
            textInputAction: TextInputAction.next,
            decoration: _field(),
          ),
          const SizedBox(height: 14),
          _SectionLabel('تاریخ اعتبار'),
          InkWell(
            onTap: _pickExpiry,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _expiryLabel == null
                      ? AppColors.border
                      : AppColors.primary,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 19,
                    color: _expiryLabel == null
                        ? AppColors.textMuted
                        : AppColors.primaryDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _expiryLabel ?? 'انتخاب تاریخ اعتبار',
                      style: textTheme.bodyMedium?.copyWith(
                        color: _expiryLabel == null
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        fontWeight:
                            _expiryLabel == null ? null : FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _SectionLabel('تصویر پروانه فعالیت'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.all(12),
            radius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_licenseFile != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        Image.file(
                          _licenseFile!,
                          width: double.infinity,
                          height: 160,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 120,
                            color: AppColors.backgroundAccent,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              size: 40,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: Colors.greenAccent,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'آماده بررسی ادمین',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _licenseDocLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _showLicensePickerSheet,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('تغییر تصویر پروانه'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _licenseFile = null;
                          _licenseDocLabel = '';
                        }),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 15,
                          color: Colors.red,
                        ),
                        label: const Text(
                          'حذف',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFF0F766E).withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.badge_outlined,
                          color: Color(0xFF0F766E),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'پروانه یا مجوز رسمی رسانه',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'عکس واضح یا تصویر اسکن‌شده از پروانه را بارگذاری کنید تا در پنل مدیریت بررسی شود.',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _showLicensePickerSheet,
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 18,
                      ),
                      label: const Text('انتخاب تصویر پروانه (گالری یا دوربین)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionLabel('لوگوی رسانه'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.all(12),
            radius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _showLogoPickerSheet,
                          child: MediaLogoAvatar(
                            initials: _name.text.trim().isEmpty ? 'م' : _nameLogo(),
                            colorIndex: _logoColorIndex,
                            logoUrl: _logoFile?.path,
                            size: 64,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: GestureDetector(
                            onTap: _showLogoPickerSheet,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_logoFile != null) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                  color: Color(0xFF0F766E),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'تصویر لوگو انتخاب شد',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF0F766E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _showLogoPickerSheet,
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text('تغییر'),
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => setState(() => _logoFile = null),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'حذف',
                                    style: TextStyle(color: Colors.red, fontSize: 12),
                                  ),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            Text(
                              'بارگذاری لوگوی تصویری رسانه',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'می‌توانید تصویر رسمی نشان رسانه را انتخاب کنید یا از حروف اختصاری استفاده نمایید.',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _showLogoPickerSheet,
                              icon: const Icon(Icons.add_photo_alternate_outlined, size: 17),
                              label: const Text('انتخاب تصویر لوگو'),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Text(
                  _logoFile != null
                      ? 'رنگ تم نشان رسانه:'
                      : 'رنگ نماد (در صورت عدم انتخاب تصویر یا حروف اختصاری):',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < mediaLogoPalette.length; i++)
                      InkWell(
                        onTap: () => setState(() => _logoColorIndex = i),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: mediaLogoPalette[i],
                            shape: BoxShape.circle,
                            border: _logoColorIndex == i
                                ? Border.all(
                                    color: AppColors.textPrimary,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: _logoColorIndex == i
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionLabel('معرفی کوتاه (اختیاری)'),
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 4,
            decoration: _field(hint: 'یک پاراگراف درباره رسانه'),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isEditing
                    ? 'ثبت تغییرات و ارسال مجدد درخواست'
                    : 'ثبت درخواست تأیید رسانه',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _nameLogo() {
    final parts = _name.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'م';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF0F766E) : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? const Color(0xFF0F766E) : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
          ),
        ),
      ),
    );
  }
}
