import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/features/representatives/domain/models/rich_body.dart';

/// رندر زیبای متن + تصاویر میانی گزارش/فعالیت/مطلب.
class RichBodyView extends StatelessWidget {
  const RichBodyView({
    required this.body,
    this.textStyle,
    this.showImages = true,
    this.maxTextBlocks,
    super.key,
  });

  final String body;
  final TextStyle? textStyle;
  final bool showImages;
  final int? maxTextBlocks;

  void _openImage(BuildContext context, String imageUrl, String caption) {
    showDialog(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.94),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: AppCachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (caption.trim().isNotEmpty)
              Positioned(
                bottom: 24,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = RichBodyCodec.parse(body);
    if (blocks.isEmpty) {
      return Text(
        'محتوایی ثبت نشده است.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
            ),
      );
    }

    final defaultTextStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          height: 1.75,
          color: AppColors.textPrimary,
        );

    final textBlocks = blocks.whereType<RichTextBlock>().toList();
    final visibleTextCount = maxTextBlocks != null
        ? textBlocks.length.clamp(0, maxTextBlocks!)
        : textBlocks.length;
    var renderedText = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in blocks) ...[
          if (block is RichTextBlock && renderedText < visibleTextCount)
            Builder(
              builder: (_) {
                renderedText++;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _RichFormattedText(
                    text: block.text,
                    baseStyle:
                        textStyle ?? defaultTextStyle ?? const TextStyle(),
                  ),
                );
              },
            )
          else if (showImages && block is RichImageBlock)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: () => _openImage(context, block.url, block.caption),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 10,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AppCachedNetworkImage(
                              imageUrl: block.url,
                              fit: BoxFit.cover,
                              errorWidget: Container(
                                color: AppColors.backgroundAccent,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.broken_image_outlined,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.zoom_in_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (block.caption.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      block.caption,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _RichFormattedText extends StatelessWidget {
  const _RichFormattedText({
    required this.text,
    required this.baseStyle,
  });

  final String text;
  final TextStyle baseStyle;

  static final _boldRe = RegExp(r'\*\*([^*]+)\*\*');

  TextSpan _buildInlineSpan(String line, TextStyle style) {
    final matches = _boldRe.allMatches(line).toList();
    if (matches.isEmpty) {
      return TextSpan(text: line, style: style);
    }
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        children.add(
          TextSpan(text: line.substring(cursor, m.start), style: style),
        );
      }
      children.add(
        TextSpan(
          text: m.group(1),
          style: style.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < line.length) {
      children.add(TextSpan(text: line.substring(cursor), style: style));
    }
    return TextSpan(children: children);
  }

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final rawLine in lines) ...[
          if (rawLine.trim() == '---')
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: AppColors.divider, height: 1),
            )
          else if (rawLine.trimLeft().startsWith('## ') ||
              rawLine.trimLeft().startsWith('# '))
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Text.rich(
                _buildInlineSpan(
                  rawLine.trimLeft().replaceFirst(RegExp(r'^#{1,2}\s+'), ''),
                  baseStyle.copyWith(
                    fontSize: (baseStyle.fontSize ?? 15) + 2.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            )
          else if (rawLine.trimLeft().startsWith('> '))
            Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: const Border(
                  right: BorderSide(color: AppColors.primary, width: 3),
                ),
              ),
              child: Text.rich(
                _buildInlineSpan(
                  rawLine.trimLeft().substring(2),
                  baseStyle.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else if (rawLine.trimLeft().startsWith('- ') ||
              rawLine.trimLeft().startsWith('• '))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7, left: 8),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: AppColors.primary,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      _buildInlineSpan(
                        rawLine.trimLeft().substring(2),
                        baseStyle,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (rawLine.trim().isEmpty)
            const SizedBox(height: 6)
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text.rich(_buildInlineSpan(rawLine, baseStyle)),
            ),
        ],
      ],
    );
  }
}
