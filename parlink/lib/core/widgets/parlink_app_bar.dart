import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';

/// AppBar شیشه‌ای پارلینک.
PreferredSizeWidget parlinkAppBar(
  BuildContext context, {
  required String title,
  String? subtitle,
  List<Widget>? actions,
  bool implyLeading = true,
  PreferredSizeWidget? bottom,
}) {
  final Widget titleWidget;
  if (subtitle == null) {
    titleWidget = Text(title);
  } else {
    titleWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }

  return AppBar(
    title: titleWidget,
    actions: actions,
    automaticallyImplyLeading: implyLeading,
    bottom: bottom,
    flexibleSpace: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: ColoredBox(
          color: AppColors.glassFill.withValues(alpha: 0.55),
        ),
      ),
    ),
  );
}
