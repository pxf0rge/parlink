import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';

/// ویجت نمایش و کش هوشمند تصویر با لودینگ شکیل حین دانلود
class AppCachedNetworkImage extends StatelessWidget {
  const AppCachedNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.placeholder,
    this.errorWidget,
    this.errorBuilder,
    this.color,
    this.colorBlendMode,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final Widget? placeholder;
  final Widget? errorWidget;
  final ImageErrorWidgetBuilder? errorBuilder;
  final Color? color;
  final BlendMode? colorBlendMode;
  final int? memCacheWidth;
  final int? memCacheHeight;

  @override
  Widget build(BuildContext context) {
    final cleanUrl = imageUrl.trim();
    if (cleanUrl.isEmpty) {
      if (errorBuilder != null) {
        return errorBuilder!(context, 'Empty image URL', null);
      }
      return errorWidget ?? _buildError(context);
    }

    Widget image = CachedNetworkImage(
      imageUrl: cleanUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      color: color,
      colorBlendMode: colorBlendMode,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      placeholder: (context, url) => placeholder ?? _buildPlaceholder(context),
      errorWidget: (context, url, error) {
        if (errorBuilder != null) {
          return errorBuilder!(context, error, null);
        }
        return errorWidget ?? _buildError(context);
      },
      fadeInDuration: const Duration(milliseconds: 250),
      fadeOutDuration: const Duration(milliseconds: 150),
    );

    if (shape == BoxShape.circle) {
      return ClipOval(child: image);
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }

  Widget _buildPlaceholder(BuildContext context) {
    final minDim = (width != null && height != null)
        ? math.min(width!, height!)
        : (width ?? height ?? 48.0);
    final indicatorSize = (minDim * 0.38).clamp(16.0, 32.0);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        shape: shape,
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: indicatorSize,
        height: indicatorSize,
        child: CircularProgressIndicator(
          strokeWidth: indicatorSize < 22 ? 2.0 : 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColors.primary.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final minDim = (width != null && height != null)
        ? math.min(width!, height!)
        : (width ?? height ?? 48.0);
    final iconSize = (minDim * 0.45).clamp(16.0, 40.0);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.08),
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        shape: shape,
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        size: iconSize,
        color: AppColors.textMuted,
      ),
    );
  }
}

/// ImageProvider با کش دیسک برای استفاده در CircleAvatar یا DecorationImage
ImageProvider? appCachedImageProvider(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  return CachedNetworkImageProvider(url.trim());
}
