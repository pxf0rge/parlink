/// بلوک‌های متن/تصویر داخل گزارش و فعالیت.
/// فرمت ذخیره‌سازی در body: متن معمولی + تصاویر به‌شکل `![caption](url)`
sealed class RichBodyBlock {
  const RichBodyBlock();
}

class RichTextBlock extends RichBodyBlock {
  const RichTextBlock(this.text);
  final String text;
}

class RichImageBlock extends RichBodyBlock {
  const RichImageBlock({required this.url, this.caption = ''});
  final String url;
  final String caption;
}

abstract final class RichBodyCodec {
  static final _imageRe = RegExp(
    r'!\[([^\]]*)\]\(([^)]+)\)',
    multiLine: true,
  );

  static List<RichBodyBlock> parse(String body) {
    final raw = body.trim();
    if (raw.isEmpty) return const [];

    final blocks = <RichBodyBlock>[];
    var cursor = 0;
    for (final match in _imageRe.allMatches(raw)) {
      final before = raw.substring(cursor, match.start).trim();
      if (before.isNotEmpty) {
        blocks.add(RichTextBlock(before));
      }
      blocks.add(
        RichImageBlock(
          url: match.group(2)!.trim(),
          caption: (match.group(1) ?? '').trim(),
        ),
      );
      cursor = match.end;
    }
    final after = raw.substring(cursor).trim();
    if (after.isNotEmpty) {
      blocks.add(RichTextBlock(after));
    }
    return blocks;
  }

  static String encode(List<RichBodyBlock> blocks) {
    final parts = <String>[];
    for (final b in blocks) {
      if (b is RichTextBlock) {
        final t = b.text.trim();
        if (t.isNotEmpty) parts.add(t);
      } else if (b is RichImageBlock) {
        final cap = b.caption.trim();
        parts.add('![$cap](${b.url})');
      }
    }
    return parts.join('\n\n');
  }

  static String plainPreview(String body, {int max = 120}) {
    var text = body.replaceAll(_imageRe, ' ');
    text = text
        .replaceAll(RegExp(r'^#{1,3}\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^>\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^[-•]\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^---+$', multiLine: true), ' ')
        .replaceAll('**', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.length <= max) return text;
    return '${text.substring(0, max - 1)}…';
  }

  static String? firstImageUrl(String body) {
    final match = _imageRe.firstMatch(body);
    final url = match?.group(2)?.trim();
    if (url == null || url.isEmpty) return null;
    return url;
  }

  static int imageCount(String body) => _imageRe.allMatches(body).length;
}
