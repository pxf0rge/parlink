import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/auth/presentation/widgets/province_city_pickers.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_background.dart';

class _RegistrationRoleOption {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isSharaf;

  const _RegistrationRoleOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isSharaf = true,
  });
}

const List<_RegistrationRoleOption> _kRoleOptions = [
  _RegistrationRoleOption(
    id: 'citizen',
    title: 'شهروند عادی',
    subtitle: 'پیگیری مطالبات مردمی، ارتباط با نماینده و مشارکت در قوانین',
    icon: Icons.person_rounded,
    color: Color(0xFF0F766E),
    isSharaf: false,
  ),
  _RegistrationRoleOption(
    id: 'university_prof',
    title: 'استاد و هیئت علمی دانشگاه',
    subtitle: 'تحلیل راهبردی، داوری مقالات و تدوین سیاست‌نامه مجلس',
    icon: Icons.school_rounded,
    color: Color(0xFF0284C7),
  ),
  _RegistrationRoleOption(
    id: 'specialist',
    title: 'کارشناس و متخصص ارشد صنعتی و اجرایی',
    subtitle: 'حل مسائل فنی، ارزیابی میدانی و اصلاح مقررات',
    icon: Icons.work_rounded,
    color: Color(0xFF00A898),
  ),
  _RegistrationRoleOption(
    id: 'young_innovator',
    title: 'نوآور و نخبگان جوان',
    subtitle: 'ایده‌های تحول‌آفرین، فناوری‌های نوظهور و چالش‌های مجلس',
    icon: Icons.lightbulb_rounded,
    color: Color(0xFFE8A317),
  ),
  _RegistrationRoleOption(
    id: 'civic_lead',
    title: 'تشکل‌ها، سمن‌ها و فعالان اجتماعی',
    subtitle: 'دیده‌بانی مردمی، ثبت شواهد میدانی و پیوست عدالت',
    icon: Icons.groups_rounded,
    color: Color(0xFF059669),
  ),
  _RegistrationRoleOption(
    id: 'press_rep',
    title: 'خبرنگار و تحلیل‌گر رسانه‌ای',
    subtitle: 'بسته رسانه‌ای، گفتمان‌سازی و شفافیت قانون‌گذاری',
    icon: Icons.mic_rounded,
    color: Color(0xFFE11D48),
  ),
  _RegistrationRoleOption(
    id: 'student',
    title: 'دانشجو و دانش‌آموز پژوهشگر',
    subtitle: 'مأموریت‌های حل مسئله و مسیر رشد نخبگی',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF8B5CF6),
  ),
];

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({
    super.key,
    required this.registrationToken,
    this.phoneNumber,
    this.prefill = const RegistrationPrefill(),
  });

  final String registrationToken;
  final String? phoneNumber;
  final RegistrationPrefill prefill;

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _auth = AuthRepository();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _organizationController = TextEditingController();
  final _jobTitleController = TextEditingController();
  final _focusAreaController = TextEditingController();

  CityOption? _selectedCity;
  String _selectedRoleId = 'citizen';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _firstNameController.text = widget.prefill.firstName;
    _lastNameController.text = widget.prefill.lastName;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _organizationController.dispose();
    _jobTitleController.dispose();
    _focusAreaController.dispose();
    super.dispose();
  }

  _RegistrationRoleOption get _activeRoleOption {
    return _kRoleOptions.firstWhere(
      (r) => r.id == _selectedRoleId,
      orElse: () => _kRoleOptions.first,
    );
  }

  void _showRolePicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'انتخاب جایگاه و نقش در سامانه',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'نقش شما به‌صورت دائمی در سامانه ثبت شده و صفحه خانه متناسب با آن پیکربندی می‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.55,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _kRoleOptions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final option = _kRoleOptions[index];
                      final isSelected = option.id == _selectedRoleId;

                      return InkWell(
                        onTap: () {
                          setState(() => _selectedRoleId = option.id);
                          Navigator.pop(context);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected ? option.color.withAlpha(20) : AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? option.color : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: option.color.withAlpha(25),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(option.icon, color: option.color, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          option.title,
                                          style: TextStyle(
                                            fontFamily: 'Vazirmatn',
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: isSelected ? option.color : AppColors.textPrimary,
                                          ),
                                        ),
                                        if (option.isSharaf) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: option.color.withAlpha(30),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'پارلینک شرف',
                                              style: TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: option.color,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      option.subtitle,
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 10.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                Icon(Icons.check_circle_rounded, color: option.color, size: 20),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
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

    setState(() => _submitting = true);
    try {
      await _auth.completeRegistration(
        registrationToken: widget.registrationToken,
        firstName: firstName,
        lastName: lastName,
        cityId: _selectedCity!.id,
        role: _selectedRoleId,
        organization: _organizationController.text.trim(),
        jobTitle: _jobTitleController.text.trim(),
        focusArea: _focusAreaController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } on ApiException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeRoleOption;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'تکمیل ثبت‌نام و انتخاب جایگاه'),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SplashBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AuthGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'اطلاعات و جایگاه شما',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'اطلاعات هویتی، شهر و جایگاه خود را مشخص فرمایید تا امکانات و داشبورد مرتبط فعال گردد.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                    ),
                    if (widget.phoneNumber != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'شماره همراه: ${widget.phoneNumber}',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // فیلدهای نام و نام خانوادگی
                    TextField(
                      controller: _firstNameController,
                      decoration: _fieldDecoration('نام'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _lastNameController,
                      decoration: _fieldDecoration('نام خانوادگی'),
                    ),
                    const SizedBox(height: 14),

                    // انتخاب استان و شهر
                    ProvinceCityPickers(
                      onCityChanged: (city) => setState(() => _selectedCity = city),
                    ),
                    const SizedBox(height: 18),

                    // انتخاب نقش و جایگاه کاربری در پارلینک
                    const Text(
                      'نقش و جایگاه شما در پارلینک:',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _showRolePicker,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: active.color.withAlpha(20),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: active.color.withAlpha(80), width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: active.color.withAlpha(30),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(active.icon, color: active.color, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        active.title,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: active.color,
                                        ),
                                      ),
                                      if (active.isSharaf) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: active.color.withAlpha(30),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'پارلینک شرف',
                                            style: TextStyle(
                                              fontFamily: 'Vazirmatn',
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: active.color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    active.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),

                    // فیلدهای تکمیلی نخبگی در صورت انتخاب نقشی غیر از شهروند عادی
                    if (active.isSharaf) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: active.color.withAlpha(50)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.verified_user_rounded, color: active.color, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'مشخصات نخبگی (شبکه فرهیختگان پارلینک)',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: active.color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _organizationController,
                              decoration: _fieldDecoration('دانشگاه / نهاد / شرکت متبوع'),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _jobTitleController,
                              decoration: _fieldDecoration('عنوان یا رتبه تخصصی / شغلی'),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _focusAreaController,
                              decoration: _fieldDecoration('حوزه تمرکز تخصصی (اختیاری)'),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                    AuthPrimaryButton(
                      label: 'تکمیل ثبت‌نام و ورود به سامانه',
                      loading: _submitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }
}
