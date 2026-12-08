import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/theme/app_theme.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/app_shell.dart';
import 'package:parlink_representatives_web/presentation/auth/login_page.dart';
import 'package:parlink_representatives_web/presentation/onboarding/onboarding_page.dart';
import 'package:parlink_representatives_web/presentation/splash/splash_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MockStore.instance.ensureSeeded();
  MockStore.remoteEnabled = true;
  runApp(const ParlinkRepresentativesApp());
}

class ParlinkRepresentativesApp extends StatelessWidget {
  const ParlinkRepresentativesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Parlink Representatives',
      theme: AppTheme.light,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        PersianMaterialLocalizations.delegate,
        PersianCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fa')],
      locale: const Locale('fa'),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // در صفحه‌های عریض، کل اپ در یک ستون وسط‌چین (حداکثر ۱۲۰۰) قرار می‌گیرد
              // تا چیدمان دسکتاپ مرتب باشد و محتوا کشیده نشود.
              return ColoredBox(
                color: AppColors.background,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: SizedBox(
                      width: double.infinity,
                      height: constraints.maxHeight,
                      child: child!,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashPage(),
        '/onboarding': (_) => const OnboardingPage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const AppShellPage(),
      },
    );
  }
}
