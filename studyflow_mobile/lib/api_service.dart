
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:5080';

  static Map<String, String> get jsonHeaders => {
        'Content-Type': 'application/json',
      };

  static Map<String, dynamic> readResponse(http.Response response) {
    final text = utf8.decode(response.bodyBytes);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(text) as Map<String, dynamic>;
    }

    if (response.statusCode == 401) {
      throw Exception('E-posta veya şifre hatalı.');
    }

    String message = text;

    try {
      final decoded = jsonDecode(text);

      if (decoded is String) {
        message = decoded;
      } else if (decoded is Map) {
        message = decoded['title']?.toString() ?? text;
      }
    } catch (_) {}

    throw Exception(message);
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register'),
            headers: jsonHeaders,
            body: jsonEncode({
              'fullName': name,
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return readResponse(response);
    } on SocketException {
      throw Exception('API bağlantısı kurulamadı.');
    } on TimeoutException {
      throw Exception('Sunucudan yanıt alınamadı.');
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: jsonHeaders,
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 15));

      return readResponse(response);
    } on SocketException {
      throw Exception('API bağlantısı kurulamadı.');
    } on TimeoutException {
      throw Exception('Sunucudan yanıt alınamadı.');
    }
  }

  static Future<Map<String, dynamic>> getMe(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/api/auth/me'),
            headers: {
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      return readResponse(response);
    } on SocketException {
      throw Exception('API bağlantısı kurulamadı.');
    } on TimeoutException {
      throw Exception('Sunucudan yanıt alınamadı.');
    }
  }
}
