import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';

@pragma('vm:entry-point')
Future<void> repFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  bool _initialized = false;
  String? _lastToken;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(repFirebaseBackgroundHandler);

      // درخواست مجوز اعلان از کاربر (در اندروید ۱۳+ و iOS)
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          unawaited(syncDeviceToken(token));
        }

        // گوش دادن به تغییرات یا تمدید توکن توسط گوگل
        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
          unawaited(syncDeviceToken(newToken));
        });
      }

      // پیام‌های دریافتی هنگام باز بودن برنامه
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('Rep FCM Foreground message: ${message.notification?.title}');
        }
      });

      // لمس اعلان در حالت پس‌زمینه
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('Rep FCM Opened app: ${message.data}');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print('Rep PushNotificationService init error: $e');
      }
    }
  }

  /// ثبت توکن دستگاه نماینده/مسئول دفتر در بک‌اند
  Future<void> syncDeviceToken([String? token]) async {
    try {
      final tokenValue = await AppPrefs.accessToken();
      if (tokenValue == null || tokenValue.isEmpty) {
        // نماینده هنوز لاگین نکرده است
        return;
      }

      final fcmToken = token ?? await FirebaseMessaging.instance.getToken();
      if (fcmToken == null || fcmToken.isEmpty || fcmToken == _lastToken) {
        return;
      }

      final platform = kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android');
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/notifications/register-device');

      await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $tokenValue',
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'fcm_token': fcmToken,
          'platform': platform,
        }),
      );

      _lastToken = fcmToken;
      if (kDebugMode) {
        print('Rep FCM token registered with server successfully.');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error syncing Rep FCM token with backend: $e');
      }
    }
  }

  /// لغو ثبت توکن هنگام خروج از حساب نماینده
  Future<void> unregisterDeviceToken() async {
    try {
      final tokenValue = await AppPrefs.accessToken();
      if (tokenValue == null || tokenValue.isEmpty) return;

      final fcmToken = _lastToken ?? await FirebaseMessaging.instance.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        final uri = Uri.parse('${ApiConfig.baseUrl}/api/notifications/unregister-device');
        await http.post(
          uri,
          headers: {
            'Authorization': 'Bearer $tokenValue',
            'Content-Type': 'application/json; charset=utf-8',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'fcm_token': fcmToken,
          }),
        );
      }
      _lastToken = null;
    } catch (_) {}
  }
}
