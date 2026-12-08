import 'package:flutter/material.dart';

/// پالت دنیای بازی قوانین — استخراج‌شده از تصاویر
/// `hub_bg` / `road_path` / `world_card` / `milestone`.
abstract final class LawGameColors {
  /// شن و کاغذ پوستی (پس‌زمینهٔ حیاط و جاده)
  static const Color voidDeep = Color(0xFFF5E9D4);
  static const Color voidMid = Color(0xFFE8D5B8);
  static const Color voidLift = Color(0xFFD4B896);

  /// فیروزهٔ کاشی و قاب جهان (world_card / milestone)
  static const Color accent = Color(0xFF2E8B7A);
  static const Color accentSoft = Color(0xFF4AA894);
  static const Color accentGlow = Color(0xFF7BC4B5);

  /// آب حوض / کاشی عمیق‌تر
  static const Color teal = Color(0xFF1A7A78);

  /// آجر و خاک حیاط
  static const Color brick = Color(0xFF8B5E3C);

  /// سنگ ماسه‌ای و نقش طلایی قاب
  static const Color gold = Color(0xFFC9A05C);

  /// سبز سرو و برگ
  static const Color success = Color(0xFF3D6B45);
  static const Color danger = Color(0xFFB4533C);

  /// متن روی زمینهٔ گرم
  static const Color textPrimary = Color(0xFF3D2E22);
  static const Color textSecondary = Color(0xFF6B5340);
  static const Color textMuted = Color(0xFF9A7B62);

  /// کارت کاغذی روی تصویر — مات‌تر برای خوانایی متن
  static const Color glass = Color(0xF5FFF8F0);
  static const Color glassBorder = Color(0x808B5E3C);
  static const Color card = Color(0xFFFBF5EB);

  /// آسمان مهتابی دوردست (road_path)
  static const Color skyMist = Color(0xFFB8C8D0);

  static const LinearGradient worldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFAF3E6), voidDeep, voidMid],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [accentSoft, accent, Color(0xFF1F6B5E)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE2C88A), gold, Color(0xFFA67C32)],
  );

  static const String hubBackgroundAsset = 'assets/law_game/hub_bg.png';
  static const String roadPathAsset = 'assets/law_game/road_path.png';
  static const String worldCardAsset = 'assets/law_game/world_card.png';
  static const String milestoneAsset = 'assets/law_game/milestone.png';
}
