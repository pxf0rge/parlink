import 'dart:convert';

import 'package:flutter/foundation.dart';

class NetworkLogger {
  const NetworkLogger._();

  static void logRequest({
    required String method,
    required Uri uri,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    if (!kDebugMode) return;

    final buffer = StringBuffer('\n');
    buffer.writeln('╔══════════════════════════════════════════════════════════════');
    buffer.writeln('║  🌐  $method  ${uri.toString()}');
    buffer.writeln('╠══════════════════════════════════════════════════════════════');

    if (headers != null && headers.isNotEmpty) {
      buffer.writeln('║  Headers:');
      for (final entry in headers.entries) {
        buffer.writeln('║    ${_formatHeader(entry.key, entry.value)}');
      }
    }

    if (body != null && body.isNotEmpty) {
      buffer.writeln('║  Request:');
      buffer.write(_indentBlock(_prettyJson(body), prefix: '║    '));
    }

    buffer.writeln('╚══════════════════════════════════════════════════════════════\n');
    debugPrint(buffer.toString());
  }

  static void logResponse({
    required String method,
    required Uri uri,
    required int statusCode,
    required String body,
    Map<String, dynamic>? requestBody,
  }) {
    if (!kDebugMode) return;

    final statusIcon = _statusIcon(statusCode);
    final buffer = StringBuffer('\n');
    buffer.writeln('╔══════════════════════════════════════════════════════════════');
    buffer.writeln('║  $statusIcon  $method  ${uri.toString()}');
    buffer.writeln('╠══════════════════════════════════════════════════════════════');
    buffer.writeln('║  Status: $statusCode ${_statusLabel(statusCode)}');

    if (requestBody != null && requestBody.isNotEmpty) {
      buffer.writeln('║  Request:');
      buffer.write(_indentBlock(_prettyJson(requestBody), prefix: '║    '));
    }

    buffer.writeln('║  Response:');
    buffer.write(_indentBlock(_prettyBody(body), prefix: '║    '));
    buffer.writeln('╚══════════════════════════════════════════════════════════════\n');
    debugPrint(buffer.toString());
  }

  static String _prettyJson(Map<String, dynamic> data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } on Object {
      return data.toString();
    }
  }

  static String _prettyBody(String body) {
    if (body.isEmpty) return '(empty)';
    try {
      final decoded = jsonDecode(body);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } on Object {
      return body;
    }
  }

  static String _indentBlock(String text, {required String prefix}) {
    final lines = text.split('\n');
    final buffer = StringBuffer();
    for (final line in lines) {
      buffer.writeln('$prefix$line');
    }
    return buffer.toString();
  }

  static String _formatHeader(String key, String value) {
    final lower = key.toLowerCase();
    if (lower == 'authorization' && value.startsWith('Bearer ')) {
      final token = value.substring(7);
      if (token.length <= 12) {
        return '$key: Bearer ***';
      }
      return '$key: Bearer ${token.substring(0, 6)}...${token.substring(token.length - 4)}';
    }
    return '$key: $value';
  }

  static String _statusIcon(int code) {
    if (code >= 200 && code < 300) return '✅';
    if (code >= 400 && code < 500) return '⚠️';
    if (code >= 500) return '❌';
    return 'ℹ️';
  }

  static String _statusLabel(int code) {
    return switch (code) {
      200 => 'OK',
      201 => 'Created',
      204 => 'No Content',
      400 => 'Bad Request',
      401 => 'Unauthorized',
      403 => 'Forbidden',
      404 => 'Not Found',
      409 => 'Conflict',
      422 => 'Unprocessable Entity',
      429 => 'Too Many Requests',
      500 => 'Internal Server Error',
      502 => 'Bad Gateway',
      _ => '',
    };
  }
}
