import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_receipt_page.dart';

/// ویزارد ۳ مرحله‌ای ثبت پیشنهاد مطابق با طراحی‌های مدرن پارلینک
class CreateSuggestionPage extends StatefulWidget {
  const CreateSuggestionPage({
    super.key,
    this.initialType,
    this.initialTargetOffice,
    this.initialTargetRepresentativeId,
  });

  final SuggestionType? initialType;
  final String? initialTargetOffice;
  final int? initialTargetRepresentativeId;

  @override
  State<CreateSuggestionPage> createState() => _CreateSuggestionPageState();
}

class _CreateSuggestionPageState extends State<CreateSuggestionPage> {
  final _suggestionsRepo = SuggestionsRepository();
  final _titleController = TextEditingController();
  final _problemController = TextEditingController();
  final _solutionController = TextEditingController();

  int _currentStep = 1; // 1, 2, 3
  SuggestionType _selectedType = SuggestionType.publicServiceImprovement;
  bool _publishPublicly = true; // عمومی vs فقط دفتر
  bool _isSubmitting = false;

  // انتخاب محدوده جغرافیایی
  LocationScope _locationScope = LocationScope.city;
  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedNeighborhood;

  // انتخاب نماینده / دفتر
  int? _targetRepresentativeId;
  String? _targetOfficeName;
  String? _targetRepresentativeRole;
  String? _targetRepresentativeAvatar;

  // پیوست مدرک یا تصویر
  String? _attachmentUrl;
  String? _attachmentName;
  int? _attachmentSize;
  String? _attachmentMime;
  bool _isUploadingAttachment = false;

  AuthUser? _user;

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
    if (widget.initialTargetOffice != null) {
      _targetOfficeName = widget.initialTargetOffice!;
    }
    if (widget.initialTargetRepresentativeId != null) {
      _targetRepresentativeId = widget.initialTargetRepresentativeId;
    }
    _bootstrap();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _problemController.dispose();
    _solutionController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final user = await AuthSessionStorage().readCachedUser();
    if (mounted && user != null) {
      setState(() {
        _user = user;
        _selectedProvince = user.province;
        _selectedCity = user.cityName;
        if (user.cityName != null && user.cityName!.isNotEmpty) {
          _locationScope = LocationScope.city;
        } else if (user.province != null && user.province!.isNotEmpty) {
          _locationScope = LocationScope.region;
        } else {
          _locationScope = LocationScope.country;
        }
      });
    }

    // دریافت نماینده پیش‌فرض حوزه کاربر در صورت عدم تعیین قبلی
    if (_targetRepresentativeId == null && _targetOfficeName == null) {
      try {
        final repResult = await RepresentativesRepository().fetchParlinkRepresentatives(
          page: 1,
          perPage: 5,
          province: user?.province,
        );
        if (mounted && repResult.items.isNotEmpty) {
          final defaultRep = repResult.items.first;
          setState(() {
            _targetRepresentativeId = defaultRep.id;
            _targetOfficeName = 'دفتر ${defaultRep.fullName}';
            _targetRepresentativeRole = defaultRep.constituencyLabel ?? 'نماینده حوزه انتخابیه شما';
            _targetRepresentativeAvatar = defaultRep.photoUrl;
          });
        }
      } catch (_) {}
    }
  }

  String _getLocationScopeDisplayLabel() {
    return switch (_locationScope) {
      LocationScope.country => 'سراسر کشور (ملی)',
      LocationScope.region => 'استانی (${_selectedProvince != null && _selectedProvince!.isNotEmpty ? _selectedProvince : 'مشخص‌نشده'})',
      LocationScope.city => 'شهری (${_selectedCity != null && _selectedCity!.isNotEmpty ? _selectedCity : (_selectedProvince ?? 'مشخص‌نشده')})',
      LocationScope.neighborhood => 'محله‌ای (${_selectedNeighborhood != null && _selectedNeighborhood!.isNotEmpty ? _selectedNeighborhood : (_selectedCity ?? 'مشخص‌نشده')})',
    };
  }

  String _getTypeTitle(SuggestionType type) {
    return switch (type) {
      SuggestionType.newLaw => 'قانون جدید',
      SuggestionType.amendLaw => 'اصلاح یک قانون',
      SuggestionType.repealLaw => 'لغو یک قانون',
      SuggestionType.publicServiceImprovement => 'بهبود خدمات عمومی',
      SuggestionType.problemAndSolution => 'یک مسئله و راهکار',
    };
  }

  String _getTypeIconPath(SuggestionType type) {
    return switch (type) {
      SuggestionType.newLaw => 'assets/images/3d/icon_3d_new_law.png',
      SuggestionType.amendLaw => 'assets/images/3d/icon_3d_edit_law.png',
      SuggestionType.repealLaw => 'assets/images/3d/icon_3d_repeal_law.png',
      SuggestionType.publicServiceImprovement => 'assets/images/3d/icon_3d_public_services.png',
      SuggestionType.problemAndSolution => 'assets/images/3d/icon_3d_problem_solution.png',
    };
  }

  void _goToStep2() {
    setState(() => _currentStep = 2);
  }

  void _goToStep3() {
    if (_titleController.text.trim().isEmpty) {
      _showWarning('لطفاً عنوان پیشنهاد را وارد کنید.');
      return;
    }
    if (_problemController.text.trim().isEmpty) {
      _showWarning('لطفاً بخش «چه مشکلی وجود دارد؟» را تکمیل کنید.');
      return;
    }
    if (_solutionController.text.trim().isEmpty) {
      _showWarning('لطفاً بخش «راه پیشنهادی شما چیست؟» را تکمیل کنید.');
      return;
    }
    setState(() => _currentStep = 3);
  }

  void _showWarning(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFB45309),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickAndUploadAttachment() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploadingAttachment = true);
      final bytes = await picked.readAsBytes();
      if (bytes.length > 25 * 1024 * 1024) {
        _showWarning('حجم فایل نباید بیش از ۲۵ مگابایت باشد.');
        return;
      }

      final uploaded = await _suggestionsRepo.uploadAttachment(
        bytes: bytes,
        filename: picked.name,
      );

      if (mounted) {
        setState(() {
          _attachmentUrl = uploaded['url']?.toString();
          _attachmentName = uploaded['name']?.toString() ?? picked.name;
          _attachmentSize = uploaded['size'] is num ? (uploaded['size'] as num).toInt() : bytes.length;
          _attachmentMime = uploaded['mime']?.toString() ?? 'image/jpeg';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('پیوست با موفقیت بارگذاری شد.'),
            backgroundColor: Color(0xFF065A42),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showWarning(e is ApiException ? e.message : 'خطا در بارگذاری پیوست.');
      }
    } finally {
      if (mounted) setState(() => _isUploadingAttachment = false);
    }
  }

  Future<void> _pickRepresentative() async {
    final selected = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => const RepresentativesPage(
          isPicker: true,
          title: 'انتخاب نماینده یا دفتر مخاطب',
        ),
      ),
    );

    if (selected != null && mounted) {
      if (selected is Representative) {
        setState(() {
          _targetRepresentativeId = selected.id;
          _targetOfficeName = 'دفتر ${selected.fullName}';
          _targetRepresentativeAvatar = selected.photoUrl;
          _targetRepresentativeRole = selected.constituencyLabel ?? 'نماینده مجلس شورای اسلامی';
        });
      } else if (selected is CouncilMemberItem) {
        setState(() {
          _targetRepresentativeId = selected.id;
          _targetOfficeName = 'دفتر شورا: ${selected.fullName}';
          _targetRepresentativeAvatar = selected.fullPhotoUrl ?? selected.photoUrl;
          _targetRepresentativeRole = '${selected.role} • ${selected.district}';
        });
      }
    }
  }

  void _showLocationScopeBottomSheet() {
    LocationScope tempScope = _locationScope;
    final provCtrl = TextEditingController(text: _selectedProvince ?? '');
    final cityCtrl = TextEditingController(text: _selectedCity ?? '');
    final neighCtrl = TextEditingController(text: _selectedNeighborhood ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'انتخاب محدودهٔ جغرافیایی پیشنهاد',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'محدوده اثرگذاری و پیگیری پیشنهاد خود را مشخص کنید.',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 16),

                      _buildScopeTile(
                        scope: LocationScope.country,
                        title: 'کشور (ملی)',
                        subtitle: 'موضوع در سطح سراسری و قوانین کلی کشور است',
                        icon: Icons.public_rounded,
                        current: tempScope,
                        onTap: () => setModalState(() => tempScope = LocationScope.country),
                      ),
                      const SizedBox(height: 8),

                      _buildScopeTile(
                        scope: LocationScope.region,
                        title: 'استان',
                        subtitle: 'مربوط به یک استان معین',
                        icon: Icons.map_rounded,
                        current: tempScope,
                        onTap: () => setModalState(() => tempScope = LocationScope.region),
                      ),
                      if (tempScope == LocationScope.region) ...[
                        const SizedBox(height: 6),
                        _buildBottomSheetInput(
                          controller: provCtrl,
                          label: 'نام استان',
                          hint: 'مثلاً: تهران، اصفهان، خراسان رضوی',
                        ),
                      ],
                      const SizedBox(height: 8),

                      _buildScopeTile(
                        scope: LocationScope.city,
                        title: 'شهر / شهرستان',
                        subtitle: 'مربوط به امور شهری و خدمات محلی یک شهر',
                        icon: Icons.location_city_rounded,
                        current: tempScope,
                        onTap: () => setModalState(() => tempScope = LocationScope.city),
                      ),
                      if (tempScope == LocationScope.city) ...[
                        const SizedBox(height: 6),
                        _buildBottomSheetInput(
                          controller: provCtrl,
                          label: 'نام استان',
                          hint: 'مثلاً: فارس',
                        ),
                        const SizedBox(height: 6),
                        _buildBottomSheetInput(
                          controller: cityCtrl,
                          label: 'نام شهر',
                          hint: 'مثلاً: شیراز',
                        ),
                      ],
                      const SizedBox(height: 8),

                      _buildScopeTile(
                        scope: LocationScope.neighborhood,
                        title: 'محله / منطقه',
                        subtitle: 'مربوط به یک محله یا ناحیه خاص شهری',
                        icon: Icons.store_mall_directory_rounded,
                        current: tempScope,
                        onTap: () => setModalState(() => tempScope = LocationScope.neighborhood),
                      ),
                      if (tempScope == LocationScope.neighborhood) ...[
                        const SizedBox(height: 6),
                        _buildBottomSheetInput(
                          controller: cityCtrl,
                          label: 'نام شهر',
                          hint: 'مثلاً: تهران',
                        ),
                        const SizedBox(height: 6),
                        _buildBottomSheetInput(
                          controller: neighCtrl,
                          label: 'نام محله یا منطقه',
                          hint: 'مثلاً: نارمک، ستارخان، منطقه ۵',
                        ),
                      ],

                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _locationScope = tempScope;
                            if (provCtrl.text.trim().isNotEmpty) {
                              _selectedProvince = provCtrl.text.trim();
                            }
                            if (cityCtrl.text.trim().isNotEmpty) {
                              _selectedCity = cityCtrl.text.trim();
                            }
                            if (neighCtrl.text.trim().isNotEmpty) {
                              _selectedNeighborhood = neighCtrl.text.trim();
                            }
                          });
                          Navigator.of(ctx).pop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF065A42),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'تأیید و ذخیره محدوده',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildScopeTile({
    required LocationScope scope,
    required String title,
    required String subtitle,
    required IconData icon,
    required LocationScope current,
    required VoidCallback onTap,
  }) {
    final isSelected = scope == current;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF065A42) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? const Color(0xFF065A42) : const Color(0xFF94A3B8),
              size: 20,
            ),
            const SizedBox(width: 12),
            Icon(icon, color: isSelected ? const Color(0xFF065A42) : const Color(0xFF64748B), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? const Color(0xFF065A42) : const Color(0xFF0F2925),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSheetInput({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF0F2925)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF065A42)),
        hintStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF94A3B8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF065A42), width: 1.5),
        ),
      ),
    );
  }

  Future<void> _submitProposal() async {
    if (_targetRepresentativeId == null || _targetRepresentativeId! <= 0) {
      _showWarning('لطفاً ابتدا نماینده یا عضو شورای هدف را انتخاب کنید.');
      return;
    }

    setState(() => _isSubmitting = true);

    final title = _titleController.text.trim();
    final problem = _problemController.text.trim();
    final solution = _solutionController.text.trim();
    final fullDescription = 'مسئله:\n$problem\n\nراه‌حل پیشنهادی:\n$solution';

    try {
      final req = SuggestionCreateRequest(
        suggestionType: _selectedType,
        locationScope: _locationScope,
        location: SuggestionLocation(
          countryName: 'ایران',
          provinceName: _selectedProvince,
          cityName: _selectedCity,
          neighborhoodName: _selectedNeighborhood,
          cityId: _user?.cityId?.toString(),
          provinceId: _user?.provinceId?.toString(),
        ),
        title: title,
        description: fullDescription,
        publishToPeopleNetwork: _publishPublicly,
        relatedDomains: [_getTypeTitle(_selectedType)],
        attachmentUrl: _attachmentUrl,
        attachmentName: _attachmentName,
        attachmentSize: _attachmentSize,
        attachmentMime: _attachmentMime,
        targetRepresentativeId: _targetRepresentativeId,
        targetOfficeName: _targetOfficeName,
      );

      final result = await _suggestionsRepo.create(req);
      final generatedCode = result.id.isNotEmpty
          ? result.id.replaceAll(RegExp(r'\D'), '').padLeft(4, '0')
          : '1001';

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SuggestionReceiptPage(
            suggestionCode: generatedCode.isEmpty ? '1001' : generatedCode,
            title: title,
            targetOffice: _targetOfficeName ?? 'دفتر نماینده',
            isPublic: _publishPublicly,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showWarning(e is ApiException ? e.message : 'خطا در ثبت پیشنهاد: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F2925)),
            onPressed: () {
              if (_currentStep > 1) {
                setState(() => _currentStep--);
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          centerTitle: true,
          title: Text(
            _currentStep == 3 ? 'مرور و ارسال' : 'ثبت پیشنهاد',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // نوار پیشرفت مراحل سگمنتی
              _buildProgressHeader(),

              // محتوای قابل اسکرول مرحله فعال
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: switch (_currentStep) {
                    1 => _buildStep1Category(),
                    2 => _buildStep2Form(),
                    _ => _buildStep3Review(),
                  },
                ),
              ),

              // نوار دکمه‌های پایینی چسبان
              _buildStickyBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader() {
    final stepLabel = switch (_currentStep) {
      1 => '۱ از ۳',
      2 => '۲ از ۳',
      _ => '۳ از ۳',
    };

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'گام‌های ثبت پیشنهاد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                stepLabel,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF065A42),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // نوار سگمنتی ۳ بخشی
          Row(
            children: [
              for (var s = 1; s <= 3; s++) ...[
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: s <= _currentStep ? const Color(0xFF065A42) : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (s < 3) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // مرحله ۱: انتخاب موضوع
  // --------------------------------------------------------------------------
  Widget _buildStep1Category() {
    const types = [
      SuggestionType.newLaw,
      SuggestionType.amendLaw,
      SuggestionType.repealLaw,
      SuggestionType.publicServiceImprovement,
      SuggestionType.problemAndSolution,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // تصویرسازی و هدر
        Center(
          child: Image.asset(
            'assets/images/3d/hero_lightbulb_burst.png',
            width: 140,
            height: 140,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.lightbulb_rounded,
              size: 80,
              color: Color(0xFF065A42),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'پیشنهاد شما دربارهٔ چیست؟',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'نزدیک‌ترین گزینه را انتخاب کنید.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 20),

        // فهرست کارت‌های رادیویی با آیکون‌های ۳بعدی
        for (final t in types) ...[
          _buildSelectableTypeCard(t),
          const SizedBox(height: 10),
        ],

        const SizedBox(height: 12),
        // بنر راهنمای نگارش ساده ایده با آیکون کتاب باز
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/3d/icon_3d_open_book.png',
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.menu_book_rounded, color: Color(0xFF16A34A), size: 30),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'قرار نیست متن حقوقی بنویسید؛\nایده را با زبان خودتان توضیح دهید.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF166534),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSelectableTypeCard(SuggestionType type) {
    final isSelected = _selectedType == type;
    final title = _getTypeTitle(type);
    final iconPath = _getTypeIconPath(type);

    return InkWell(
      onTap: () => setState(() => _selectedType = type),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F8F4) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? const Color(0xFF065A42) : const Color(0xFFE5EBE8),
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // دایره رادیویی در سمت راست (RTL)
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF065A42) : const Color(0xFF94A3B8),
                  width: 2,
                ),
                color: isSelected ? const Color(0xFF065A42) : Colors.transparent,
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(Icons.circle, size: 8, color: Colors.white),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            // عنوان در وسط
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? const Color(0xFF065A42) : const Color(0xFF0F2925),
                ),
              ),
            ),
            // آیکون سه‌بعدی متناظر در سمت چپ
            Image.asset(
              iconPath,
              width: 42,
              height: 42,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.article_outlined, color: Color(0xFF065A42), size: 30),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // مرحله ۲: نوشتن ایده
  // --------------------------------------------------------------------------
  Widget _buildStep2Form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // تگ موضوع انتخاب‌شده در بالا
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFDCF5ED),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFF065A42).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 14, color: Color(0xFF065A42)),
                const SizedBox(width: 6),
                Text(
                  _getTypeTitle(_selectedType),
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065A42),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // هدر مرحله
        Center(
          child: Image.asset(
            'assets/images/3d/hero_doc_write.png',
            width: 120,
            height: 120,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.edit_note_rounded,
              size: 70,
              color: Color(0xFF065A42),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'ایده‌تان را ساده بنویسید',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'با چند جمله، مسئله و راه‌حل پیشنهادی خود را بیان کنید.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 20),

        // ۱. عنوان پیشنهاد
        _buildInputLabel('عنوان پیشنهاد'),
        const SizedBox(height: 6),
        _buildTextField(
          semanticsIdentifier: SemanticsIds.suggestionCreateTitle,
          semanticLabel: 'عنوان پیشنهاد',
          controller: _titleController,
          hint: 'مثلاً: کلاس‌های مهارت در ساعت عصر',
          maxLines: 1,
        ),
        const SizedBox(height: 16),

        // ۲. چه مشکلی وجود دارد؟
        _buildInputLabel('چه مشکلی وجود دارد؟'),
        const SizedBox(height: 6),
        _buildTextField(
          semanticsIdentifier: SemanticsIds.suggestionCreateProblem,
          semanticLabel: 'چه مشکلی وجود دارد؟',
          controller: _problemController,
          hint: 'کلاس‌ها بیشتر صبح برگزار می‌شوند و شاغلان نمی‌توانند شرکت کنند.',
          maxLines: 3,
        ),
        const SizedBox(height: 16),

        // ۳. راه پیشنهادی شما چیست؟
        _buildInputLabel('راه پیشنهادی شما چیست؟'),
        const SizedBox(height: 6),
        _buildTextField(
          semanticsIdentifier: SemanticsIds.suggestionCreateSolution,
          semanticLabel: 'راه پیشنهادی شما چیست؟',
          controller: _solutionController,
          hint: 'چند کلاس عصر برگزار شود و نتیجهٔ اجرای آزمایشی بررسی شود.',
          maxLines: 3,
        ),
        const SizedBox(height: 18),

        // بخش مدرک یا پیوست واقعی
        if (_isUploadingAttachment)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF065A42)),
                ),
                SizedBox(width: 10),
                Text(
                  'در حال بارگذاری پیوست...',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF065A42),
                  ),
                ),
              ],
            ),
          )
        else if (_attachmentName != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Row(
              children: [
                const Icon(Icons.attach_file_rounded, color: Color(0xFF16A34A), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _attachmentName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF166534),
                        ),
                      ),
                      if (_attachmentSize != null)
                        Text(
                          '${(_attachmentSize! / 1024).toStringAsFixed(1)} کیلوبایت',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626), size: 20),
                  onPressed: () {
                    setState(() {
                      _attachmentUrl = null;
                      _attachmentName = null;
                      _attachmentSize = null;
                      _attachmentMime = null;
                    });
                  },
                ),
              ],
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: _pickAndUploadAttachment,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF065A42),
              side: const BorderSide(color: Color(0xFF065A42), width: 1.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.attach_file_rounded, size: 20),
            label: const Text(
              'افزودن مدرک یا تصویر (اختیاری)',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

        const SizedBox(height: 14),

        // هشدار حریم خصوصی
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7).withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, size: 18, color: Color(0xFFB45309)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'اطلاعات شخصی دیگران را در متن یا پیوست نگذارید.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // مرحله ۳: مرور و ارسال
  // --------------------------------------------------------------------------
  Widget _buildStep3Review() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // کارت خلاصه پیشنهاد با دکمه ویرایش
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCF5ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'پیشنهاد شما',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF065A42),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _currentStep = 2),
                    icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF065A42)),
                    label: const Text(
                      'ویرایش متن',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF065A42),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _titleController.text.trim(),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2925),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _problemController.text.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              if (_attachmentName != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.attach_file_rounded, size: 16, color: Color(0xFF065A42)),
                    const SizedBox(width: 4),
                    Text(
                      'پیوست: $_attachmentName',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF065A42),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // محدوده جغرافیایی واقعی با دکمه تغییر مکان
        _buildInputLabel('این پیشنهاد مربوط به کجاست؟'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 22, color: Color(0xFF065A42)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _getLocationScopeDisplayLabel(),
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F2925),
                  ),
                ),
              ),
              TextButton(
                onPressed: _showLocationScopeBottomSheet,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF065A42),
                ),
                child: const Text(
                  'تغییر مکان',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // دفتر مقصد بررسی واقعی
        _buildInputLabel('برای بررسی به'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              // کره آواتار یا تصویر واقعی
              if (_targetRepresentativeAvatar != null && _targetRepresentativeAvatar!.trim().isNotEmpty)
                ClipOval(
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: AppCachedNetworkImage(
                      imageUrl: _targetRepresentativeAvatar!.trim(),
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorWidget: Container(
                        width: 44,
                        height: 44,
                        color: const Color(0xFFDCF5ED),
                        alignment: Alignment.center,
                        child: Text(
                          _targetOfficeName != null && _targetOfficeName!.isNotEmpty
                              ? _targetOfficeName!.characters.first
                              : 'ن',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF065A42),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCF5ED),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _targetOfficeName != null && _targetOfficeName!.isNotEmpty
                        ? _targetOfficeName!.characters.first
                        : 'ن',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF065A42),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _targetOfficeName ?? 'دفتر نماینده منتخب',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2925),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const VerifiedSeal(size: 16),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _targetRepresentativeRole ?? 'نماینده یا عضو شورا',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _pickRepresentative,
                child: const Text(
                  'تغییر دفتر',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065A42),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // سطح دسترسی: چه کسانی ببینند؟
        _buildInputLabel('چه کسانی ببینند؟'),
        const SizedBox(height: 8),
        _buildVisibilityOption(
          isPublic: true,
          title: 'عمومی',
          desc: 'نام نمایشی، متن و پیوست‌های انتخابی شما دیده می‌شود.',
          iconPath: 'assets/images/3d/icon_3d_eye_visibility.png',
        ),
        const SizedBox(height: 8),
        _buildVisibilityOption(
          isPublic: false,
          title: 'فقط دفتر',
          desc: 'فقط شما و دفتر انتخاب‌شده می‌بینید.',
          iconPath: 'assets/images/3d/icon_3d_group_office.png',
        ),
        const SizedBox(height: 18),

        // بنر نظارت بر محتوا
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF475569)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'نسخهٔ عمومی پس از بررسی محتوا منتشر می‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // سلب مسئولیت حقوقی
        const Text(
          'انتشار یا تعداد حمایت‌ها، پذیرش پیشنهاد را تضمین نمی‌کند.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            color: Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildVisibilityOption({
    required bool isPublic,
    required String title,
    required String desc,
    required String iconPath,
  }) {
    final isSelected = _publishPublicly == isPublic;

    return InkWell(
      onTap: () => setState(() => _publishPublicly = isPublic),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F8F4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF065A42) : const Color(0xFFE2E8F0),
            width: isSelected ? 2.0 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF065A42) : const Color(0xFF94A3B8),
                  width: 2,
                ),
                color: isSelected ? const Color(0xFF065A42) : Colors.transparent,
              ),
              child: isSelected
                  ? const Center(child: Icon(Icons.circle, size: 8, color: Colors.white))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? const Color(0xFF065A42) : const Color(0xFF0F2925),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Image.asset(
              iconPath,
              width: 38,
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.visibility_outlined, color: Color(0xFF065A42), size: 28),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // نوار چسبان پایین (Sticky Action Bar)
  // --------------------------------------------------------------------------
  Widget _buildStickyBottomBar() {
    final primaryLabel = switch (_currentStep) {
      1 => 'ادامه؛ نوشتن ایده',
      2 => 'ادامه؛ مقصد و انتشار',
      _ => 'تأیید و ارسال پیشنهاد',
    };

    final onPrimary = switch (_currentStep) {
      1 => _goToStep2,
      2 => _goToStep3,
      _ => _submitProposal,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: Semantics(
              identifier: _currentStep == 3
                  ? SemanticsIds.suggestionCreateSubmit
                  : SemanticsIds.suggestionCreateNext,
              label: primaryLabel,
              button: true,
              enabled: !_isSubmitting,
              child: FilledButton(
                onPressed: _isSubmitting ? null : onPrimary,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF065A42),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        primaryLabel,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0A281E),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required int maxLines,
    String? semanticsIdentifier,
    String? semanticLabel,
  }) {
    return Semantics(
      identifier: semanticsIdentifier,
      label: semanticLabel ?? hint,
      textField: true,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13.5,
            color: Color(0xFF0F2925),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF94A3B8),
            ),
            contentPadding: const EdgeInsets.all(14),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
