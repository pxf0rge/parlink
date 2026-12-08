import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';

/// Parlink brand mark. Pick the asset by background:
/// - light/white → solid [AppAssets.icon]
/// - dark/colored → [AppAssets.iconTransparent]
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    this.height = 96,
    this.width,
    this.onLightBackground = true,
    this.fit = BoxFit.contain,
    super.key,
  });

  /// Solid icon for light surfaces.
  const BrandLogo.light({
    this.height = 96,
    this.width,
    this.fit = BoxFit.contain,
    super.key,
  }) : onLightBackground = true;

  /// Transparent icon for dark or tinted surfaces.
  const BrandLogo.dark({
    this.height = 96,
    this.width,
    this.fit = BoxFit.contain,
    super.key,
  }) : onLightBackground = false;

  final double height;
  final double? width;
  final bool onLightBackground;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.iconTransparent,
      height: height,
      width: width,
      fit: fit,
      filterQuality: FilterQuality.high,
    );
  }
}
