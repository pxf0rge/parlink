import 'package:flutter/material.dart';
import 'package:parlink/core/router/app_shell_page.dart' as citizen_shell;
import 'package:parlink_representatives/domain/store/mock_store.dart' as rep_store;
import 'package:parlink_representatives/presentation/app_shell.dart' as rep_shell;

/// ورودی هوشمند خانه در اپلیکیشن اندروید یکپارچه:
/// بر اساس نشست احراز هویت شده، کاربر نماینده به پنل نمایندگی
/// و کاربر عادی به نمای شهروندی هدایت می‌شود بدون امکان سوییچ دستی.
class UnifiedHomeGate extends StatelessWidget {
  const UnifiedHomeGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: rep_store.MockStore.instance,
      builder: (context, _) {
        final hasRepSession = rep_store.MockStore.instance.sessionPhone.isNotEmpty;
        if (hasRepSession) {
          return const rep_shell.AppShellPage();
        }
        return const citizen_shell.AppShellPage();
      },
    );
  }
}
