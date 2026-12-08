import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';

/// هدر بازگشت استاندارد صفحات پارلینک شرف:
/// عنوان صفحه در سمت راست و دکمه بازگشت (با جهت فلش `<` در RTL) در سمت چپ.
class SharafBackHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final IconData icon;
  final double iconSize;
  final double buttonSize;
  final double titleFontSize;
  final Color titleColor;
  final Color borderColor;
  final double borderRadius;
  final String? semanticsIdentifier;

  const SharafBackHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.icon = Icons.chevron_right,
    this.iconSize = 20,
    this.buttonSize = 34,
    this.titleFontSize = 17,
    this.titleColor = const Color(0xFF173B42),
    this.borderColor = const Color(0xFFCCD9CE),
    this.borderRadius = 9,
    this.semanticsIdentifier,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: titleFontSize,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
        ),
        const SizedBox(width: 10),
        AppSemantics(
          identifier: semanticsIdentifier ?? SemanticsIds.sharafHeaderBack,
          label: 'بازگشت',
          button: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(borderRadius),
              child: Container(
                width: buttonSize,
                height: buttonSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: Border.all(color: borderColor),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: iconSize,
                  color: const Color(0xFF08775F),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ناوبری یکپارچه صفحات پارلینک شرف روی Navigator ریشه (بدون نوار پایین)
/// همراه با انتقال امن Cubitهای فعال شرف به صفحه مقصد.
abstract final class SharafNav {
  static Widget wrapWithExistingCubits(BuildContext context, Widget page) {
    var wrapped = page;
    try {
      final homeCubit = context.read<SharafHomeCubit>();
      wrapped = BlocProvider<SharafHomeCubit>.value(
        value: homeCubit,
        child: wrapped,
      );
    } catch (_) {}
    try {
      final authCubit = context.read<SharafAuthCubit>();
      wrapped = BlocProvider<SharafAuthCubit>.value(
        value: authCubit,
        child: wrapped,
      );
    } catch (_) {}
    return wrapped;
  }

  static Future<T?> push<T>(BuildContext context, Widget page) {
    final wrapped = wrapWithExistingCubits(context, page);
    return Navigator.of(context, rootNavigator: true).push<T>(
      MaterialPageRoute<T>(builder: (_) => wrapped),
    );
  }

  static Future<T?> pushReplacement<T, TO>(
    BuildContext context,
    Widget page, {
    TO? result,
  }) {
    final wrapped = wrapWithExistingCubits(context, page);
    return Navigator.of(context, rootNavigator: true).pushReplacement<T, TO>(
      MaterialPageRoute<T>(builder: (_) => wrapped),
      result: result,
    );
  }
}
