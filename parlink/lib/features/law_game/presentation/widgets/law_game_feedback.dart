import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// بازخورد یکپارچه بازی: haptic + SystemSound (بدون asset صوتی جدا).
class LawGameFeedback {
  LawGameFeedback._();

  static bool soundsEnabled = true;
  static bool hapticsEnabled = true;

  static Future<void> tap() async {
    if (hapticsEnabled) await HapticFeedback.selectionClick();
    if (soundsEnabled) SystemSound.play(SystemSoundType.click);
  }

  static Future<void> correct() async {
    if (hapticsEnabled) await HapticFeedback.lightImpact();
    if (soundsEnabled) SystemSound.play(SystemSoundType.click);
  }

  static Future<void> incorrect() async {
    if (hapticsEnabled) await HapticFeedback.heavyImpact();
    if (soundsEnabled) SystemSound.play(SystemSoundType.alert);
  }

  static Future<void> lock() async {
    if (hapticsEnabled) await HapticFeedback.heavyImpact();
  }

  static Future<void> celebrate() async {
    if (hapticsEnabled) await HapticFeedback.mediumImpact();
    if (soundsEnabled) SystemSound.play(SystemSoundType.click);
  }

  static Future<void> portal() async {
    if (hapticsEnabled) await HapticFeedback.mediumImpact();
  }
}

/// مدت انیمیشن با احترام به reduced motion سیستم.
Duration lawGameAnim(
  BuildContext context, {
  required Duration normal,
  Duration reduced = Duration.zero,
}) {
  if (MediaQuery.disableAnimationsOf(context)) return reduced;
  return normal;
}

bool lawGameReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);
