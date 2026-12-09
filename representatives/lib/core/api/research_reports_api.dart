import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';

class ResearchReportsApi {
  static Future<Map<String, dynamic>?> getFrequencyAnalytics({
    int? year,
    String? office,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (year != null && year > 0) queryParams['year'] = year.toString();
      if (office != null && office.trim().isNotEmpty) queryParams['office'] = office.trim();

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/reports/analytics/frequency').replace(queryParameters: queryParams);
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (e) {
      // Fallback
    }
    return null;
  }

  static Future<Map<String, dynamic>?> getReports({
    int page = 1,
    int perPage = 20,
    String? query,
    String? office,
    String? reportType,
    int? year,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'perPage': perPage.toString(),
      };
      if (query != null && query.trim().isNotEmpty) queryParams['q'] = query.trim();
      if (office != null && office.trim().isNotEmpty) queryParams['office'] = office.trim();
      if (reportType != null && reportType.trim().isNotEmpty) queryParams['reportType'] = reportType.trim();
      if (year != null && year > 0) queryParams['year'] = year.toString();

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/reports').replace(queryParameters: queryParams);
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> getFilters() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/reports/filters');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> getReport(int id) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/reports/$id');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (_) {}
    return null;
  }
}
