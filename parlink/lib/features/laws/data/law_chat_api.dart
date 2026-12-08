import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/features/laws/domain/models/law_chat.dart';

/// ارتباط با چت‌بات و سرگذشت قوانین در بک‌اند پارلینک.
abstract final class LawChatApi {
  static const String audience = 'citizen';

  static Future<LawChatResult?> chat(
    String message,
    List<LawChatTurn> history,
  ) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/laws/chat');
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

  static Future<LawHistory?> lawHistory(int id) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/laws/$id/history');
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
