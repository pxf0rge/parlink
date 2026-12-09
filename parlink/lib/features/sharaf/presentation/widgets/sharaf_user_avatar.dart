import 'package:flutter/material.dart';

/// ویجت آواتار واقعی کاربر در سامانه شرف:
/// نمایش تصویر واقعی پروفایل کاربر؛ و در صورت عدم وجود تصویر،
/// نمایش پلیس‌هولدر استاندارد و شکیل (حرف اول نام یا آیکون اختصاصی) همراه با حلقه پیشرفت.
class SharafUserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String? fullName;
  final double size;
  final double? progress;
  final bool showProgressBadge;
  final VoidCallback? onTap;

  const SharafUserAvatar({
    super.key,
    this.avatarUrl,
    this.fullName,
    this.size = 56,
    this.progress,
    this.showProgressBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cleanName = (fullName ?? '').trim();
    final initial = cleanName.isNotEmpty ? cleanName.replaceFirst('دکتر ', '').replaceFirst('مهندس ', '').trim() : '';
    final letter = initial.isNotEmpty ? initial.characters.first : '';

    Widget avatarContent;
    if (avatarUrl != null && avatarUrl!.trim().isNotEmpty) {
      avatarContent = Image.network(
        avatarUrl!.trim(),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(letter),
      );
    } else {
      avatarContent = _buildPlaceholder(letter);
    }

    final avatarCircle = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: ClipOval(child: avatarContent),
    );

    if (progress == null || progress! <= 0) {
      return GestureDetector(
        onTap: onTap,
        child: avatarCircle,
      );
    }

    final ringSize = size + 10;
    final percentInt = (progress! * 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: ringSize,
            height: ringSize,
            child: CircularProgressIndicator(
              value: progress!.clamp(0.0, 1.0),
              strokeWidth: 3.5,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE8B842)),
              backgroundColor: const Color(0xFFE7EFEA),
            ),
          ),
          avatarCircle,
          if (showProgressBadge)
            Positioned(
              bottom: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1C2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: Text(
                  '$percentInt٪',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF795310),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(String letter) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFE6F3EF),
            Color(0xFFD3EBE4),
          ],
        ),
      ),
      child: Center(
        child: letter.isNotEmpty
            ? Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF00A898),
                ),
              )
            : Icon(
                Icons.person_rounded,
                size: size * 0.52,
                color: const Color(0xFF00A898),
              ),
      ),
    );
  }
}
