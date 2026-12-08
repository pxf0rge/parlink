import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:parlink_representatives/core/services/push_notification_service.dart';
import 'package:parlink_representatives/core/theme/app_theme.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/app_shell.dart';
import 'package:parlink_representatives/presentation/auth/login_page.dart';
import 'package:parlink_representatives/presentation/onboarding/onboarding_page.dart';
import 'package:parlink_representatives/presentation/splash/splash_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } on Object {
    // وب یا تست
  }
  unawaited(PushNotificationService.instance.initialize());
  MockStore.remoteEnabled = true;
  MockStore.instance.ensureSeeded();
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
          child: child!,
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
