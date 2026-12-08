import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_theme.dart';

void main() {
  test('تم بازی قوانین تم روشن ایرانی با فونت Vazirmatn می‌سازد', () {
    final theme = LawGameTheme.light();
    expect(theme.brightness, Brightness.light);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    expect(theme.colorScheme.primary, LawGameColors.accent);
    expect(theme.scaffoldBackgroundColor, LawGameColors.voidDeep);
  });

  test('پالت بازی از فیروزه و شن تصاویر استخراج شده', () {
    expect(LawGameColors.accent, const Color(0xFF2E8B7A));
    expect(LawGameColors.gold, const Color(0xFFC9A05C));
    expect(LawGameColors.voidDeep, const Color(0xFFF5E9D4));
    expect(LawGameColors.hubBackgroundAsset, contains('hub_bg'));
    expect(LawGameColors.roadPathAsset, contains('road_path'));
  });
}
