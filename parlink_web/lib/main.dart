import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart' as rep_api;
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart' as rep_prefs;
import 'package:parlink_representatives_web/domain/session_role.dart' as rep_role;
import 'package:parlink_representatives_web/domain/store/mock_store.dart' as rep_store;
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/router/unified_home_gate.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/auth/login_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  rep_store.MockStore.remoteEnabled = true;
  rep_store.MockStore.instance.ensureSeeded();
  runApp(const ParlinkWebApp());
}

class ParlinkWebApp extends StatelessWidget {
  const ParlinkWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'پارلینک',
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
        '/': (_) => const AuthGatePage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const UnifiedHomeGate(),
      },
    );
  }
}

/// درِ ورود: اگر نشست معتبر (نماینده یا شهروند) باشد به خانه می‌رود، وگرنه صفحه ورود.
class AuthGatePage extends StatefulWidget {
  const AuthGatePage({super.key});

  @override
  State<AuthGatePage> createState() => _AuthGatePageState();
}

class _AuthGatePageState extends State<AuthGatePage> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    // ۱. بررسی نشست فعال نماینده / مسئول دفتر
    if (await rep_prefs.AppPrefs.hasAccessToken()) {
      try {
        final restored = await rep_api.RepAuthApi.tryRestoreSession();
        final repUser = restored ?? await rep_prefs.AppPrefs.sessionUser();
        if (repUser != null) {
          final role = rep_role.SessionRole.fromApi(repUser.role);
          if (role != null) {
            rep_store.MockStore.instance.signIn(
              role: role,
              phone: repUser.phone,
              fullName: repUser.fullName,
              avatarUrl: repUser.avatarUrl,
              electoralDistrict: repUser.electoralDistrict,
              representationPeriod: repUser.representationPeriod,
              province: repUser.province,
              cityName: repUser.cityName,
              supervisorFullName: repUser.supervisorFullName,
              email: repUser.email,
              bio: repUser.bio,
              cityId: repUser.cityId,
            );
            _finish('/home');
            return;
          }
        }
      } catch (_) {
        // ادامه به بررسی نشست شهروندی
      }
    }

    // ۲. بررسی نشست شهروند
    final storage = SessionStorage();
    final token = await storage.readAccessToken();
    if (token == null || token.isEmpty) {
      _finish('/login');
      return;
    }
    try {
      await ApiClient().get('/api/auth/me');
      _finish('/home');
    } on ApiException {
      await storage.clear();
      _finish('/login');
    } on Object {
      // قطع شبکه — با نشست کش‌شده وارد می‌شویم.
      _finish('/home');
    }
  }

  void _finish(String route) {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.brandGradient),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.hub_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
