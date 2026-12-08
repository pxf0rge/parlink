import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/domain/models/law_explorer.dart';

/// ارتباط با «چت‌بات قوانین» بک‌اند پارلینک.
///
/// مسیرها عمومی‌اند؛ هر خطا یعنی سرور در دسترس نیست و فراخواننده با
/// دادهٔ نمایشی محلی ادامه می‌دهد. در محیط تست هیچ درخواستی واقعی ارسال نمی‌شود.
///
/// آدرس سرور:
///  - `--dart-define=API_BASE_URL=http://192.168.x.x/parlink_backend` برای گوشی واقعی
///  - شبیه‌ساز اندروید: 10.0.2.2
///  - دسکتاپ: 127.0.0.1
abstract final class LawChatApi {
  static const bool _inTest = bool.fromEnvironment('FLUTTER_TEST');
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _lanHost = String.fromEnvironment(
    'API_LAN_HOST',
    defaultValue: '192.168.1.104',
  );
  static const String _backendPath = '/parlink_backend';
  static const String audience = 'representative';

  static String? _cachedBase;

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    if (_cachedBase != null) return _cachedBase!;
    return 'https://parlinkapp.ir$_backendPath';
  }

  static Future<String> _resolveBaseUrl() async {
    if (_override.isNotEmpty) return _override;
    if (_cachedBase != null) return _cachedBase!;
    final candidates = <String>[
      'https://parlinkapp.ir$_backendPath',
      if (Platform.isAndroid || Platform.isIOS) ...[
        'http://$_lanHost$_backendPath',
        'http://10.0.2.2$_backendPath',
      ] else ...[
        'http://127.0.0.1$_backendPath',
      ],
    ];
    for (final base in candidates) {
      try {
        final uri = Uri.parse('$base/api/health');
        final response = await http
            .get(uri, headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 3));
        if (response.statusCode == 200) {
          _cachedBase = base;
          return base;
        }
      } on Object {
        continue;
      }
    }
    return _baseUrl;
  }

  /// پرسش از چت‌بات قوانین؛ [history] چند نوبت آخر گفت‌وگو است.
  static Future<LawChatResult?> chat(
    String message,
    List<LawChatTurn> history,
  ) async {
    if (_inTest) return null;

    try {
      final base = await _resolveBaseUrl();
      final uri = Uri.parse('$base/api/laws/chat');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({
              'message': message,
              'history': history.map((t) => t.toJson()).toList(),
              'audience': audience,
            }),
          )
          .timeout(const Duration(seconds: 90));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      return LawChatResult.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  /// جزئیات کامل یک قانون از بانک قوانین.
  static Future<Map<String, dynamic>?> lawDetail(int id) async {
    if (_inTest) return null;

    try {
      final base = await _resolveBaseUrl();
      final uri = Uri.parse('$base/api/laws/$id');
      final response = await http
          .get(uri, headers: {'Accept': 'application/json; charset=utf-8'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final law = decoded['law'];
      return law is Map<String, dynamic> ? law : null;
    } on Object {
      return null;
    }
  }

  /// «سرگذشت قانون» — خط زمانی تولیدی با هوش مصنوعی.
  static Future<LawHistory?> lawHistory(int id) async {
    if (_inTest) return null;

    try {
      final base = await _resolveBaseUrl();
      final uri = Uri.parse('$base/api/laws/$id/history');
      final response = await http
          .get(uri, headers: {'Accept': 'application/json; charset=utf-8'})
          .timeout(const Duration(seconds: 120));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;

      final timeline = <LawTimelineEvent>[];
      for (final event in (decoded['timeline'] as List? ?? const [])) {
        if (event is! Map<String, dynamic>) continue;
        final kind = LawTimelineKind.values
            .where((k) => k.name == event['kind'])
            .firstOrNull;
        timeline.add(LawTimelineEvent(
          dateLabel: (event['dateLabel'] as String?) ?? '',
          title: (event['title'] as String?) ?? '',
          description: (event['description'] as String?) ?? '',
          kind: kind ?? LawTimelineKind.note,
        ));
      }

      final law = decoded['law'];
      return LawHistory(
        lawId: law is Map<String, dynamic> ? '${law['id'] ?? id}' : '$id',
        summary: (decoded['summary'] as String?) ?? '',
        timeline: timeline,
        generatedAtLabel:
            decoded['fromCache'] == true ? 'از حافظه' : 'تازه تولید شد',
      );
    } on Object {
      return null;
    }
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    for (final item in this) {
      return item;
    }
    return null;
  }
}
