import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart' as rep_store;
import 'package:parlink_representatives_web/presentation/app_shell.dart' as rep_shell;
import 'package:parlink_web/features/shell/app_shell.dart' as citizen_shell;

/// ورودی هوشمند خانه در نسخه وب:
/// اگر نماینده یا مسئول دفتر وارد شده باشد، شِل نمایندگان نمایش داده می‌شود؛
/// در غیر این صورت، شِل شهروندان.
class UnifiedHomeGate extends StatelessWidget {
  const UnifiedHomeGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (rep_store.MockStore.instance.sessionPhone.isNotEmpty) {
      return const rep_shell.AppShellPage();
    }
    return const citizen_shell.AppShellPage();
  }
}
