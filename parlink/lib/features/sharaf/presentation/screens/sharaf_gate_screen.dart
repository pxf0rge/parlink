import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_role_picker_screen.dart';

class SharafGateScreen extends StatelessWidget {
  const SharafGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SharafAuthCubit(
        SharafRepositoryImpl(),
      )..checkAuth(),
      child: BlocBuilder<SharafAuthCubit, SharafAuthState>(
        builder: (context, state) {
          if (state is SharafAuthenticated) {
            return const SharafHomeScreen();
          }

          if (state is SharafAuthLoading || state is SharafAuthInitial) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primaryDark),
                    SizedBox(height: 16),
                    Text(
                      'پارلینک شرف · شبکه راهبردی فرهیختگان',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'در حال اتصال به پایگاه اطلاعاتی مجلس شورای اسلامی...',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return const SharafRolePickerScreen();
        },
      ),
    );
  }
}
