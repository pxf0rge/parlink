import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/features/onboarding/data/models/onboarding_page_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class OnboardingRepository {
  static const String _completedKey = 'onboarding_completed';

  static Future<List<OnboardingPageModel>> loadPages() async {
    final raw = await rootBundle.loadString(AppAssets.onboardingJson);
    final decoded = jsonDecode(raw) as List<dynamic>;

    return decoded
        .map((item) => OnboardingPageModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completedKey) ?? false;
  }

  static Future<void> markOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completedKey, true);
  }
}
