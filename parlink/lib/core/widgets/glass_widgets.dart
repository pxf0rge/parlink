import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/feature_image.dart';

export 'package:parlink/core/widgets/parlink_app_bar.dart';

/// کارت شیشه‌ای استاندارد پارلینک.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.showBorder = true,
    this.showShadow = true,
    this.onTap,
    this.glass = true,
    this.semanticsIdentifier,
    this.semanticLabel,
    this.selected,
    this.button,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool showBorder;
  final bool showShadow;
  final VoidCallback? onTap;
  final bool glass;

  /// شناسه پایدار برای تست خودکار و Maestro
  final String? semanticsIdentifier;

  /// متن دسترسی‌پذیری برای صفحه‌خوان
  final String? semanticLabel;

  /// وضعیت انتخاب (برای کارت‌های قابل انتخاب)
  final bool? selected;

  /// آیا کارت نقش دکمه دارد؟ (پیش‌فرض: در صورت داشتن onTap مقدار true)
  final bool? button;

  @override
  Widget build(BuildContext context) {
    final radiusGeom = BorderRadius.circular(radius);
    final content = Padding(padding: padding, child: child);

    final material = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radiusGeom,
        child: content,
      ),
    );

    final effectiveContent = (semanticsIdentifier != null ||
            semanticLabel != null ||
            selected != null)
        ? Semantics(
            identifier: semanticsIdentifier,
            label: semanticLabel,
            button: button ?? (onTap != null),
            enabled: onTap != null,
            selected: selected,
            child: material,
          )
        : material;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radiusGeom,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radiusGeom,
        child: glass
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: radiusGeom,
                    border: showBorder
                        ? Border.all(color: AppColors.glassBorder)
                        : null,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.72),
                        AppColors.glassFill,
                      ],
                    ),
                  ),
                  child: effectiveContent,
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: radiusGeom,
                  border: showBorder
                      ? Border.all(color: AppColors.border)
                      : null,
                ),
                child: effectiveContent,
              ),
      ),
    );
  }
}

/// کارت جزئیات.
class InfoCard extends StatelessWidget {
  const InfoCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(padding: padding, child: child);
  }
}

/// باکس آیکون/تصویر امکانات.
class AccentIconBox extends StatelessWidget {
  const AccentIconBox({
    this.icon,
    this.color,
    this.size = 44,
    this.iconSize = 22,
    this.asset,
    this.showBackground = true,
    super.key,
  }) : assert(
          icon != null || asset != null,
          'AccentIconBox requires icon or asset',
        );

  final IconData? icon;
  final Color? color;
  final double size;
  final double iconSize;
  final String? asset;
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.primary;
    final resolved =
        asset ?? (icon == null ? null : ParlinkGlyphs.forIcon(icon!));
    final child = resolved != null
        ? FeatureImage(asset: resolved, size: iconSize)
        : Icon(icon ?? Icons.image_outlined, color: tint, size: iconSize);

    if (!showBackground) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: child),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint.withValues(alpha: 0.18)),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

