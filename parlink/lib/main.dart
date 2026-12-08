import 'dart:async';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:parlink/core/auth/auth_redirect.dart';
import 'package:parlink/core/router/unified_home_gate.dart';
import 'package:parlink/core/services/push_notification_service.dart';
import 'package:parlink/core/theme/app_theme.dart';
import 'package:parlink/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:parlink/features/splash/presentation/bloc/splash_cubit.dart';
import 'package:parlink/features/splash/presentation/pages/splash_page.dart';
import 'package:parlink/features/auth/presentation/pages/login_page.dart';
import 'package:parlink/features/community/data/community_store.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/support/data/support_store.dart';
import 'package:parlink/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/sharaf/sharaf_routes.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart' as rep_store;
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } on Object {
    // وب بدون firebase_options یا خطاهای اختیاری Firebase را تحمل می‌کند.
  }
  unawaited(PushNotificationService.instance.initialize());
  CommunityStore.remoteEnabled = true;
  MediaStore.remoteEnabled = true;
  SupportStore.remoteEnabled = true;

  // مقداردهی اولیه مخزن اپلیکیشن نمایندگان
  rep_store.MockStore.remoteEnabled = true;
  rep_store.MockStore.instance.ensureSeeded();

  runApp(const ProviderScope(child: ParlinkApp()));
}

class ParlinkApp extends StatelessWidget {
  const ParlinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      supportedLocales: const [Locale('fa')],
      path: 'assets/translations',
      fallbackLocale: const Locale('fa'),
      startLocale: const Locale('fa'),
      child: Builder(
        builder: (context) {
          return MaterialApp(
            navigatorKey: AuthRedirect.navigatorKey,
            debugShowCheckedModeBanner: false,
            localizationsDelegates: [
              PersianMaterialLocalizations.delegate,
              PersianCupertinoLocalizations.delegate,
              ...context.localizationDelegates,
            ],
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            title: 'Parlink',
            theme: AppTheme.light,
            builder: (context, child) {
              return Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              );
            },
            initialRoute: '/',
            routes: {
              '/': (_) => BlocProvider(
                create: (_) => SplashCubit(),
                child: const SplashPage(),
              ),
              '/onboarding': (_) => const OnboardingPage(),
              '/login': (_) => const LoginPage(),
              '/home': (_) => const UnifiedHomeGate(),
              '/profile/edit': (_) => const EditProfilePage(),
              '/suggestions/create': (_) => const CreateSuggestionPage(),
              ...SharafRoutes.routes,
            },
          );
        },
      ),
    );
  }
}
