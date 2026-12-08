import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class AppInitializer {
  static const Duration minimumSplashDuration = Duration(milliseconds: 2200);

  static Future<void> initialize() async {
    final stopwatch = Stopwatch()..start();

    await EasyLocalization.ensureInitialized();
    await SharedPreferences.getInstance();

    final remaining = minimumSplashDuration - stopwatch.elapsed;
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
  }
}
