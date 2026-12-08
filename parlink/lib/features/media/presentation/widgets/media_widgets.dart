import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/media/domain/media_models.dart';

/// پالت رنگ لوگوی رسانه‌ها (نمایشی).
const List<Color> mediaLogoPalette = [
  Color(0xFF008F82),
  Color(0xFF1B6FC2),
  Color(0xFFB45309),
  Color(0xFF7A4FB8),
  Color(0xFFC24E44),
  Color(0xFF2E7D4F),
];

Color mediaLogoColor(int index) =>
    mediaLogoPalette[index.abs() % mediaLogoPalette.length];

/// لوگوی رسانه — تصویر بارگذاری‌شده یا مربع گرد با حروف اول نام.
class MediaLogoAvatar extends StatelessWidget {
  const MediaLogoAvatar({
    required this.initials,
    required this.colorIndex,
    this.logoUrl,
    this.size = 46,
    this.radius,
    super.key,
  });

  final String initials;
  final int colorIndex;
  final String? logoUrl;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final color = mediaLogoColor(colorIndex);
    final borderRadius = BorderRadius.circular(radius ?? size * 0.3);

    final raw = logoUrl?.trim();
    if (raw != null && raw.isNotEmpty) {
      final isNetwork = raw.startsWith('http://') ||
          raw.startsWith('https://') ||
          raw.startsWith('/');

      Widget imageWidget;
      if (!isNetwork) {
        final file = File(raw);
        if (file.existsSync()) {
          imageWidget = Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildInitials(color),
          );
        } else {
          imageWidget = _buildInitials(color);
        }
      } else {
        final fullUrl = _resolveUrl(raw);
        imageWidget = CachedNetworkImage(
          imageUrl: fullUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (context, _) => Container(
            width: size,
            height: size,
            color: color.withValues(alpha: 0.1),
            alignment: Alignment.center,
            child: SizedBox(
              width: size * 0.35,
              height: size * 0.35,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
          errorWidget: (_, _, _) => _buildInitials(color),
        );
      }

      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: imageWidget,
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: borderRadius,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: _buildInitialsText(color),
    );
  }

  Widget _buildInitials(Color color) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: color.withValues(alpha: 0.14),
      child: _buildInitialsText(color),
    );
  }

  Widget _buildInitialsText(Color color) {
    return Text(
      initials,
      style: TextStyle(
        color: color,
        fontSize: size * 0.36,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  static String _resolveUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    return '$base$cleanPath';
  }
}

/// تیک آبی حساب رسانه تأییدشده — کنار نام.
class VerifiedBlueTick extends StatelessWidget {
  const VerifiedBlueTick({this.size = 16, super.key});

  final double size;

  static const Color color = Color(0xFF1D9BF0);

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.verified_rounded,
      size: size,
      color: color,
    );
  }
}

/// نام رسانه + تیک آبی در صورت تأیید.
class MediaVerifiedName extends StatelessWidget {
  const MediaVerifiedName({
    required this.name,
    this.verified = true,
    this.style,
    this.maxLines = 1,
    this.textAlign,
    this.tickSize = 16,
    super.key,
  });

  final String name;
  final bool verified;
  final TextStyle? style;
  final int maxLines;
  final TextAlign? textAlign;
  final double tickSize;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      name,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: style ??
          Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
    );
    if (!verified) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: textAlign == TextAlign.center
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: text,
        ),
        SizedBox(width: tickSize * 0.25),
        VerifiedBlueTick(size: tickSize),
      ],
    );
  }
}

/// نشان رسمی «رسانه تأییدشده» — برای کنار نام/محتوای رسانه‌های تأییدشده.
class VerifiedMediaBadge extends StatelessWidget {
  const VerifiedMediaBadge({
    this.compact = false,
    this.withBorder = false,
    super.key,
  });

  final bool compact;
  final bool withBorder;

  @override
  Widget build(BuildContext context) {
    const foreground = Color(0xFF0F766E);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F6F2),
        borderRadius: BorderRadius.circular(999),
        border: withBorder
            ? Border.all(color: foreground.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_rounded,
            size: compact ? 13 : 15,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Text(
            'رسانه تأییدشده',
            style: (compact
                    ? textTheme.labelSmall
                    : textTheme.labelMedium)
                ?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 10 : 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// وضعیت ثبت‌نام رسانه — با رنگ مناسب هر وضعیت.
class MediaStatusChip extends StatelessWidget {
  const MediaStatusChip({required this.status, super.key});

  final MediaVerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (status) {
      MediaVerificationStatus.pending => (
          const Color(0xFF9A6A00),
          const Color(0xFFFDF1DA),
          Icons.hourglass_top_rounded,
        ),
      MediaVerificationStatus.verified => (
          const Color(0xFF0F766E),
          const Color(0xFFE7F6F2),
          Icons.verified_rounded,
        ),
      MediaVerificationStatus.needsChanges => (
          const Color(0xFF1B6FC2),
          const Color(0xFFE3EEFB),
          Icons.edit_note_rounded,
        ),
      MediaVerificationStatus.rejected => (
          const Color(0xFFC24E44),
          const Color(0xFFFCEBEA),
          Icons.cancel_rounded,
        ),
      MediaVerificationStatus.expired => (
          AppColors.textSecondary,
          const Color(0xFFEFF2F3),
          Icons.schedule_rounded,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}

/// کارت محتوای رسانه — با هویت رسانه و نشان تأیید + واکنش نمایشی.
class MediaPostCard extends StatelessWidget {
  const MediaPostCard({
    required this.post,
    required this.onLike,
    this.onMediaTap,
    super.key,
  });

  final MediaPost post;
  final VoidCallback onLike;
  final VoidCallback? onMediaTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: onMediaTap,
                borderRadius: BorderRadius.circular(10),
                child: MediaLogoAvatar(
                  initials: _initials(post.mediaName),
                  colorIndex: _colorIndex(post.mediaId),
                  logoUrl: post.mediaLogoUrl,
                  size: 38,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: onMediaTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MediaVerifiedName(
                        name: post.mediaName,
                        verified: post.verified,
                        tickSize: 15,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${post.city} · ${post.dateLabel}',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (post.verified) const VerifiedMediaBadge(compact: true),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            post.body,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Material(
                color: post.likedByMe
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: onLike,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          post.likedByMe
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: post.likedByMe
                              ? AppColors.primaryDark
                              : AppColors.textMuted,
                        ),
                        if (post.likes > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            toPersianNumber(post.likes),
                            style: textTheme.labelMedium?.copyWith(
                              color: post.likedByMe
                                  ? AppColors.primaryDark
                                  : AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'گزارش رسانه',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'م';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  int _colorIndex(String id) => id.hashCode.abs();
}
