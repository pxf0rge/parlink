import 'package:flutter/material.dart';

/// Global auth redirect helper — wired to [MaterialApp.navigatorKey].
abstract final class AuthRedirect {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static bool _handling = false;

  static Future<void> handleSessionExpired() async {
    if (_handling) return;
    _handling = true;
    try {
      final context = navigatorKey.currentContext;
      if (context == null) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } finally {
      _handling = false;
    }
  }
}
