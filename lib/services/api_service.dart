import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiService {
  // GET Request
 // GET Request
static Future<dynamic> get(String endpoint) async {
  try {
    final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    print('🌐 GET: $url');

    final response = await http
        .get(url, headers: ApiConfig.headers)
        .timeout(ApiConfig.timeout);

    print('📥 Response: ${response.statusCode}');
    print('📥 Body: ${response.body}');

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      // ✅ Jika responsenya array → bungkus ke dalam Map agar seragam
      if (decoded is List) {
        return {
          'success': true,
          'data': decoded,
        };
      }

      // ✅ Kalau memang Map → langsung return aja
      return decoded;
    } else {
      throw Exception('Failed to load data: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Error GET: $e');
    rethrow;
  }
}


  // POST Request
  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      print('🌐 POST: $url');
      print('📤 Data: ${json.encode(data)}');

      final response = await http.post(
        url,
        headers: ApiConfig.headers,
        body: json.encode(data),
      ).timeout(ApiConfig.timeout);

      print('📥 Response: ${response.statusCode}');
      print('📥 Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to post data: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error POST: $e');
      rethrow;
    }
  }

  // PUT Request
  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      print('🌐 PUT: $url');

      final response = await http.put(
        url,
        headers: ApiConfig.headers,
        body: json.encode(data),
      ).timeout(ApiConfig.timeout);

      print('📥 Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update data: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error PUT: $e');
      rethrow;
    }
  }

  // DELETE Request
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      print('🌐 DELETE: $url');

      final response = await http.delete(
        url,
        headers: ApiConfig.headers,
      ).timeout(ApiConfig.timeout);

      print('📥 Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to delete data: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error DELETE: $e');
      rethrow;
    }
  }
}