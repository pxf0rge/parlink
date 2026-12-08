import 'package:flutter/material.dart';

/// شناسه پایدار و یکتای عناصر برای ابزارهای تست خودکار (Maestro) و دسترسی‌پذیری در ماژول نمایندگان.
///
/// الگوی استاندارد: `screen.component.element`
abstract final class RepSemanticsIds {
  // --- ناوبری پایین شل نمایندگی ---
  static const shellNavPeople = 'rep_shell.nav.people';
  static const shellNavActivities = 'rep_shell.nav.activities';
  static const shellNavHome = 'rep_shell.nav.home';
  static const shellNavSettings = 'rep_shell.nav.settings';
  static const shellNavProfile = 'rep_shell.nav.profile';

  // --- ورود نمایندگی ---
  static const loginPhoneInput = 'rep_login.input.phone';
  static const loginSubmit = 'rep_login.button.submit';

  // --- تنظیمات و پروفایل نمایندگی ---
  static const settingsLogout = 'rep_settings.button.logout';
  static const profileEdit = 'rep_profile.button.edit';
}

/// ویجت پوشش‌دهنده Semantics در ماژول نمایندگان
class RepSemantics extends StatelessWidget {
  const RepSemantics({
    super.key,
    required this.identifier,
    this.label,
    this.hint,
    this.button,
    this.enabled,
    this.selected,
    this.checked,
    this.textField,
    this.tooltip,
    this.excludeSemantics = false,
    required this.child,
  });

  final String identifier;
  final String? label;
  final String? hint;
  final bool? button;
  final bool? enabled;
  final bool? selected;
  final bool? checked;
  final bool? textField;
  final String? tooltip;
  final bool excludeSemantics;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (excludeSemantics) {
      return ExcludeSemantics(child: child);
    }
    return Semantics(
      identifier: identifier,
      label: label,
      hint: hint,
      button: button,
      enabled: enabled,
      selected: selected,
      checked: checked,
      textField: textField,
      tooltip: tooltip,
      child: child,
    );
  }
}

extension RepSemanticsExtension on Widget {
  Widget withRepSemantics({
    required String identifier,
    String? label,
    String? hint,
    bool? button,
    bool? enabled,
    bool? selected,
    bool? checked,
    bool? textField,
    String? tooltip,
  }) {
    return Semantics(
      identifier: identifier,
      label: label,
      hint: hint,
      button: button,
      enabled: enabled,
      selected: selected,
      checked: checked,
      textField: textField,
      tooltip: tooltip,
      child: this,
    );
  }
}
