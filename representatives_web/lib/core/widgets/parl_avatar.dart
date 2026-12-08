import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/app_cached_image.dart';

/// آواتار حروف‌اول؛ اگر [imageUrl] معتبر باشد تصویر شبکه به‌صورت دایرهٔ fit نمایش داده می‌شود.
class ParlAvatar extends StatelessWidget {
  const ParlAvatar({
    required this.initials,
    this.size = 44,
    this.tintIndex = 0,
    this.ring = false,
    this.icon,
    this.imageUrl,
    super.key,
  });

  final String initials;
  final double size;
  final int tintIndex;

  /// حلقه برند دور آواتار.
  final bool ring;

  final IconData? icon;

  /// تصویر پروفایل؛ در صورت خطا یا خالی بودن، حروف‌اول جایگزین می‌شود.
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.softTints[tintIndex % AppColors.softTints.length];
    final fg =
        AppColors.tintForegrounds[tintIndex % AppColors.tintForegrounds.length];
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;
    const ringWidth = 2.0;
    final innerSize = ring ? size - ringWidth * 2 : size;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring
            ? Border.all(color: AppColors.primary, width: ringWidth)
            : null,
        boxShadow: ring
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: ClipOval(
        child: ColoredBox(
          color: tint,
          child: SizedBox(
            width: innerSize,
            height: innerSize,
            child: hasImage
                ? AppCachedNetworkImage(
                    imageUrl: url,
                    width: innerSize,
                    height: innerSize,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    placeholder: Center(
                      child: SizedBox(
                        width: (innerSize * 0.4).clamp(14.0, 26.0),
                        height: (innerSize * 0.4).clamp(14.0, 26.0),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            fg.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                    errorWidget: _fallback(fg, innerSize),
                  )
                : _fallback(fg, innerSize),
          ),
        ),
      ),
    );
  }

  Widget _fallback(Color fg, double boxSize) {
    if (icon != null) {
      return Center(child: Icon(icon, color: fg, size: boxSize * 0.5));
    }
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: fg,
          fontSize: boxSize * 0.36,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
