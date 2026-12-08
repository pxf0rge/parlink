import 'dart:async';

import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/community/domain/community_models.dart';

/// دسترسی «پیشنهادهای مردمی» به بک‌اند پارلینک.
///
/// خروجی فهرست عمومی است؛ ثبت/لغو حمایت نیاز به نشست کاربر دارد. همه‌ی خطاها
/// (قطع شبکه، در دسترس نبودن سرور، …) به فراخواننده برمی‌گردد تا استور بتواند
/// با داده‌ی محلی به کار ادامه دهد.
class CommunityRepository {
  CommunityRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  static const Duration _timeout = Duration(seconds: 6);

  Future<List<CommunitySuggestion>> fetchSuggestions() async {
    final data = await _api.get('/api/suggestions').timeout(_timeout);
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(_fromJson)
        .toList();
  }

  Future<CommunitySuggestion> fetchSuggestion(int remoteId) async {
    final data = await _api.get('/api/suggestions/$remoteId').timeout(_timeout);
    final item = data['suggestion'] as Map<String, dynamic>? ?? const {};
    return _fromJson(item);
  }

  /// ثبت حمایت — پاسخ سرور (شمارنده قطعی) را برمی‌گرداند.
  Future<({int supportCount, bool supportedByMe})> support(int remoteId) async {
    final data = await _api
        .post('/api/suggestions/$remoteId/support')
        .timeout(_timeout);
    final s = data['suggestion'] as Map<String, dynamic>? ?? const {};
    return (
      supportCount: (s['supportCount'] as num?)?.toInt() ?? 0,
      supportedByMe: s['supportedByMe'] == true,
    );
  }

  Future<({int supportCount, bool supportedByMe})> unsupport(int remoteId) async {
    final data = await _api
        .delete('/api/suggestions/$remoteId/support')
        .timeout(_timeout);
    final s = data['suggestion'] as Map<String, dynamic>? ?? const {};
    return (
      supportCount: (s['supportCount'] as num?)?.toInt() ?? 0,
      supportedByMe: s['supportedByMe'] == true,
    );
  }

  CommunitySuggestion _fromJson(Map<String, dynamic> j) {
    final remoteId = (j['id'] as num?)?.toInt();
    final createdAt = DateTime.tryParse((j['createdAt'] ?? '').toString().replaceFirst(' ', 'T')) ??
        DateTime.now();

    final supportersRaw = j['supporters'] as List<dynamic>? ?? const [];
    return CommunitySuggestion(
      id: 'SVR-$remoteId',
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      category: _typeLabel((j['suggestionType'] ?? '').toString()),
      authorName: (j['authorName'] ?? '').toString(),
      authorCity: (j['authorCity'] ?? j['cityName'] ?? '').toString(),
      dateLabel: JalaliDates.format(createdAt),
      timeAgo: _timeAgo(createdAt),
      supportCount: (j['supportCount'] as num?)?.toInt() ?? 0,
      statusLabel: _statusLabel((j['status'] ?? '').toString()),
      supportedByMe: j['supportedByMe'] == true,
      supporters: supportersRaw
          .whereType<Map<String, dynamic>>()
          .map(
            (s) => CommunitySupporter(
              fullName: (s['fullName'] ?? '').toString(),
              city: (s['city'] ?? '').toString(),
            ),
          )
          .toList(),
      remoteId: remoteId,
    );
  }

  String _typeLabel(String type) => switch (type) {
        'newLaw' => 'قانون جدید',
        'amendLaw' => 'اصلاح قانون',
        'repealLaw' => 'لغو قانون',
        'publicServiceImprovement' => 'بهبود خدمات عمومی',
        'problemAndSolution' => 'مسئله و راهکار',
        _ => type.isEmpty ? 'پیشنهاد' : type,
      };

  String _statusLabel(String status) => switch (status) {
        'pending' => 'در انتظار بررسی ادمین',
        'under_review' => 'در حال بررسی',
        'published' => 'منتشر شده',
        'approved' => 'تأیید شده',
        'closed' => 'بسته شده',
        'archived' => 'بایگانی',
        'rejected' => 'رد شده',
        _ => 'در انتظار بررسی ادمین',
      };

  static String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'چند لحظه پیش';
    if (diff.inHours < 24) return '${toPersianDigits('${diff.inHours}')} ساعت پیش';
    if (diff.inDays < 30) return '${toPersianDigits('${diff.inDays}')} روز پیش';
    if (diff.inDays < 365) return '${toPersianDigits('${diff.inDays ~/ 30}')} ماه پیش';
    return '${toPersianDigits('${diff.inDays ~/ 365}')} سال پیش';
  }
}
