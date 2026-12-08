import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';

/// بج تایید هویت سبز رنگ با علامت تیک سفید مطابق طراحی اسکرین‌شات‌ها.
class VerifiedSeal extends StatelessWidget {
  const VerifiedSeal({
    super.key,
    this.size = 18.0,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.verifiedSeal,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Color(0xFF059669),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          size: size * 0.7,
          color: Colors.white,
        ),
      ),
    );
  }
}
