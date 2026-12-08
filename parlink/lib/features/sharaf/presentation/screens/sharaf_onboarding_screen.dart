import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';

class SharafOnboardingScreen extends StatefulWidget {
  final String phone;
  final String selectedRoleId;

  const SharafOnboardingScreen({
    super.key,
    required this.phone,
    required this.selectedRoleId,
  });

  @override
  State<SharafOnboardingScreen> createState() => _SharafOnboardingScreenState();
}

class _SharafOnboardingScreenState extends State<SharafOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _orgController = TextEditingController();
  final _titleController = TextEditingController();
  final _expertiseController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _orgController.dispose();
    _titleController.dispose();
    _expertiseController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_formKey.currentState?.validate() != true) return;

    context.read<SharafAuthCubit>().completeOnboard(
          fullName: _nameController.text.trim(),
          roleId: widget.selectedRoleId,
          organization: _orgController.text.trim(),
          title: _titleController.text.trim(),
          expertiseArea: _expertiseController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final role = SharafRole.findById(widget.selectedRoleId);

    return BlocConsumer<SharafAuthCubit, SharafAuthState>(
      listener: (context, state) {
        if (state is SharafAuthError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColors.error),
          );
        } else if (state is SharafAuthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const SharafHomeScreen()),
            (route) => false,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is SharafAuthLoading;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text(
              'تکمیل پرونده نخبگی در مجلس',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Role badge header
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: role.accentColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: role.accentColor.withAlpha(50)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: role.accentColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(role.icon, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  role.titleFa,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'شماره تایید شده: ${widget.phone}',
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'اطلاعات هویتی و تخصصی',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'این اطلاعات در شناسنامه مشارکت‌های تقنینی و استعلام‌های کارگروه‌های مجلس درج خواهد شد.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Full name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'نام و نام خانوادگی *',
                        prefixIcon: const Icon(Iconsax.user_copy, color: AppColors.primaryDark),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'نام و نام خانوادگی الزامی است' : null,
                    ),

                    const SizedBox(height: 14),

                    // Organization
                    TextFormField(
                      controller: _orgController,
                      decoration: InputDecoration(
                        labelText: 'دانشگاه، سازمان، پژوهشگاه یا شرکت',
                        prefixIcon: const Icon(Iconsax.buildings_copy, color: AppColors.primaryDark),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'سمت، مرتبه علمی یا عنوان شغلی',
                        prefixIcon: const Icon(Iconsax.award_copy, color: AppColors.primaryDark),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Expertise area
                    TextFormField(
                      controller: _expertiseController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'زمینه و حوزه تخصصی (مثال: حکمرانی آب، انرژی‌های تجدیدپذیر، هوش مصنوعی)',
                        prefixIcon: const Icon(Iconsax.document_code_copy, color: AppColors.primaryDark),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text(
                                'ثبت نهایی و ورود به میز کار راهبردی',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
