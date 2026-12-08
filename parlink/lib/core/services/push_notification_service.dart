import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';

@pragma('vm:entry-point')
Future<void> parlinkFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final ApiClient _api = ApiClient();
  final AuthSessionStorage _storage = AuthSessionStorage();
  bool _initialized = false;
  String? _lastToken;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(parlinkFirebaseBackgroundHandler);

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

      // هندل کردن پیام هنگام باز بودن اپلیکیشن (Foreground)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('FCM Foreground message: ${message.notification?.title}');
        }
      });

      // هندل کردن لمس نوتیفیکیشن در حالت پس‌زمینه
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (kDebugMode) {
          print('FCM Opened app from notification: ${message.data}');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print('PushNotificationService init error: $e');
      }
    }
  }

  /// ثبت توکن دستگاه کاربر در بک‌اند
  Future<void> syncDeviceToken([String? token]) async {
    try {
      final accessToken = await _storage.readAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        // کاربر لاگین نیست؛ پس از لاگین فراخوانی می‌شود
        return;
      }

      final fcmToken = token ?? await FirebaseMessaging.instance.getToken();
      if (fcmToken == null || fcmToken.isEmpty || fcmToken == _lastToken) {
        return;
      }

      final platform = kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android');
      await _api.post('/api/notifications/register-device', body: {
        'fcm_token': fcmToken,
        'platform': platform,
      });

      _lastToken = fcmToken;
      if (kDebugMode) {
        print('FCM token registered with server successfully.');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error syncing FCM token with backend: $e');
      }
    }
  }

  /// حذف توکن دستگاه در زمان خروج از حساب (Logout)
  Future<void> unregisterDeviceToken() async {
    try {
      final fcmToken = _lastToken ?? await FirebaseMessaging.instance.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _api.post('/api/notifications/unregister-device', body: {
          'fcm_token': fcmToken,
        });
      }
      _lastToken = null;
    } catch (_) {}
  }
}
