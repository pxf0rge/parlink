import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_otp_screen.dart';

class SharafRolePickerScreen extends StatefulWidget {
  const SharafRolePickerScreen({super.key});

  @override
  State<SharafRolePickerScreen> createState() => _SharafRolePickerScreenState();
}

class _SharafRolePickerScreenState extends State<SharafRolePickerScreen> {
  String? _selectedRoleId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'انتخاب جایگاه نخبگی در پارلینک شرف',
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
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withAlpha(50)),
              ),
              child: const Row(
                children: [
                  Icon(Iconsax.info_circle_copy, color: AppColors.primaryDark, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'جایگاه تخصصی خود را مشخص فرمایید. میز کار و فرآیندهای تقنینی متناسب با نقش شما پیکربندی خواهد شد.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: SharafRole.officialRoles.length,
                separatorBuilder: (_, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final role = SharafRole.officialRoles[index];
                  final isSelected = _selectedRoleId == role.id;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedRoleId = role.id;
                      });
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected ? role.accentColor : AppColors.border.withAlpha(160),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          if (isSelected)
                            BoxShadow(
                              color: role.accentColor.withAlpha(40),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: role.accentColor.withAlpha(isSelected ? 30 : 15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(role.icon, color: role.accentColor, size: 24),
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
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      role.subtitleFa,
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 11,
                                        color: role.accentColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? role.accentColor : AppColors.border,
                                    width: 2,
                                  ),
                                  color: isSelected ? role.accentColor : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            role.descriptionFa,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            const Text(
                              'اختیارات و مأموریت‌های این جایگاه:',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...role.capabilities.map(
                              (cap) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  children: [
                                    Icon(Iconsax.tick_circle_copy, size: 14, color: role.accentColor),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        cap,
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom Continue Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppColors.divider.withAlpha(180)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _selectedRoleId == null
                          ? null
                          : () {
                              context.read<SharafAuthCubit>().selectRole(_selectedRoleId!);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SharafOtpScreen(selectedRoleId: _selectedRoleId!),
                                ),
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade300,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'تایید نقش و ثبت‌نام با شماره همراه',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SharafOtpScreen(selectedRoleId: 'specialist'),
                        ),
                      );
                    },
                    child: const Text(
                      'قبلاً در پارلینک شرف ثبت‌نام کرده‌اید؟ ورود مستقیم',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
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
}
