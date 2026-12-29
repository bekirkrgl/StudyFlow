import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiError implements Exception {
  final int statusCode;
  final String message;

  const ApiError(this.statusCode, this.message);

  @override
  String toString() => message;
}

// Bu oturum yalnızca uygulama açıkken bellekte tutulur.
// Kalıcı giriş yapılmadığı için JWT diske yazılmıyor.
class AppSession {
  static String? token;
  static String fullName = '';
  static String role = '';

  static void clear() {
    token = null;
    fullName = '';
    role = '';
  }
}

class ApiService {
  // Android emülatöründen Windows bilgisayardaki localhost'a erişim.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL', defaultValue: 'http://10.0.2.2:5080',
  );

  static Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      if (AppSession.token == null) {
        throw const ApiError(401, 'Oturum bulunamadı. Yeniden giriş yap.');
      }
      headers['Authorization'] = 'Bearer ${AppSession.token}';
    }

    final uri = Uri.parse('$baseUrl$path');
    final payload = body == null ? null : jsonEncode(body);
    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
          break;
        case 'POST':
          response = await http.post(uri, headers: headers, body: payload)
              .timeout(const Duration(seconds: 15));
          break;
        case 'PUT':
          response = await http.put(uri, headers: headers, body: payload)
              .timeout(const Duration(seconds: 15));
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
          break;
        default:
          throw const ApiError(0, 'Desteklenmeyen HTTP yöntemi.');
      }
    } on SocketException {
      throw const ApiError(0, 'API bağlantısı kurulamadı. Backend açık mı?');
    } on TimeoutException {
      throw const ApiError(0, 'Sunucudan zamanında yanıt gelmedi.');
    } on http.ClientException {
      throw const ApiError(0, 'Ağ bağlantısı hatası.');
    }

    final raw = utf8.decode(response.bodyBytes);
    dynamic decoded;
    if (raw.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        decoded = raw;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded; // 204 No Content için null
    }

    if (response.statusCode >= 500) {
      throw ApiError(response.statusCode, 'Sunucu hatası. Lütfen tekrar dene.');
    }
    String errorMessage = 'İstek başarısız (${response.statusCode}).';
    if (decoded is String && decoded.isNotEmpty) {
      errorMessage = decoded;
    } else if (decoded is Map) {
      if (decoded['errors'] is Map) {
        final validationErrors = decoded['errors'] as Map;
        if (validationErrors.isNotEmpty) {
          final first = validationErrors.values.first;
          if (first is List && first.isNotEmpty) {
            errorMessage = first.first.toString();
          }
        }
      } else if (decoded['title'] != null) {
        errorMessage = decoded['title'].toString();
      }
    }
    if (response.statusCode == 401 && authenticated) {
      errorMessage = 'Oturum geçersiz veya süresi dolmuş. Yeniden giriş yap.';
    }
    throw ApiError(response.statusCode, errorMessage);
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await request('POST', '/api/auth/register',
        authenticated: false,
        body: {'fullName': name, 'email': email, 'password': password});
    return Map<String, dynamic>.from(result as Map);
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final result = await request('POST', '/api/auth/login',
        authenticated: false, body: {'email': email, 'password': password});
    final data = Map<String, dynamic>.from(result as Map);
    AppSession.token = data['token']?.toString();
    AppSession.fullName = data['fullName']?.toString() ?? 'Öğrenci';
    AppSession.role = data['role']?.toString() ?? 'Student';
    return data;
  }

  static Future<Map<String, dynamic>> getMe() async {
    return Map<String, dynamic>.from(
        await request('GET', '/api/auth/me') as Map);
  }

  static Future<List<Map<String, dynamic>>> getCourses() async {
    final items = await request('GET', '/api/courses') as List;
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> createCourse(String name, String description) async {
    await request('POST', '/api/courses',
        body: {'name': name, 'description': description});
  }

  static Future<void> updateCourse(
      int id, String name, String description, {int? categoryId}) async {
    await request('PUT', '/api/courses/$id', body: {
      'name': name, 'description': description, 'categoryId': categoryId,
    });
  }

  static Future<void> deleteCourse(int id) async {
    await request('DELETE', '/api/courses/$id');
  }

  static List<Map<String, dynamic>> asItems(dynamic value) =>
      (value as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

  static Future<List<Map<String, dynamic>>> getTopics(int courseId) async =>
      asItems(await request('GET', '/api/courses/$courseId/topics'));

  static Future<void> saveTopic(int courseId, String title, bool completed,
      {int? id}) async {
    await request(id == null ? 'POST' : 'PUT',
        '/api/courses/$courseId/topics${id == null ? '' : '/$id'}',
        body: {'title': title, 'isCompleted': completed});
  }

  static Future<void> deleteTopic(int courseId, int id) async {
    await request('DELETE', '/api/courses/$courseId/topics/$id');
  }

  static Future<List<Map<String, dynamic>>> getTasks() async =>
      asItems(await request('GET', '/api/tasks'));

  static Future<void> saveTask(Map<String, dynamic> data, {int? id}) async {
    await request(id == null ? 'POST' : 'PUT',
        '/api/tasks${id == null ? '' : '/$id'}', body: data);
  }

  static Future<void> deleteTask(int id) async {
    await request('DELETE', '/api/tasks/$id');
  }

  static Future<List<Map<String, dynamic>>> getPlans() async =>
      asItems(await request('GET', '/api/study-plans'));

  static Future<void> savePlan(Map<String, dynamic> data, {int? id}) async {
    await request(id == null ? 'POST' : 'PUT',
        '/api/study-plans${id == null ? '' : '/$id'}', body: data);
  }

  static Future<void> deletePlan(int id) async {
    await request('DELETE', '/api/study-plans/$id');
  }

  static Future<List<Map<String, dynamic>>> getSessions() async =>
      asItems(await request('GET', '/api/study-sessions'));

  static Future<void> createSession({
    required DateTime start,
    required DateTime end,
    int? courseId,
    String? notes,
  }) async {
    await request('POST', '/api/study-sessions', body: {
      'courseId': courseId,
      'startedAt': start.toUtc().toIso8601String(),
      'endedAt': end.toUtc().toIso8601String(),
      'notes': notes,
    });
  }

  static Future<void> deleteSession(int id) async {
    await request('DELETE', '/api/study-sessions/$id');
  }

  static Future<Map<String, dynamic>> getStatistics() async =>
      Map<String, dynamic>.from(
        await request('GET', '/api/statistics/summary') as Map);

  static Future<List<Map<String, dynamic>>> getAdminUsers() async =>
      asItems(await request('GET', '/api/admin/users'));

  static Future<void> setUserRole(int id, String role) async {
    await request('PUT', '/api/admin/users/$id/role', body: {'role': role});
  }

  static Future<List<Map<String, dynamic>>> getCategories() async =>
      asItems(await request('GET', '/api/admin/categories'));

  static Future<void> saveCategory(
      String name, String description, {int? id}) async {
    await request(id == null ? 'POST' : 'PUT',
        '/api/admin/categories${id == null ? '' : '/$id'}',
        body: {'name': name, 'description': description});
  }

  static Future<void> deleteCategory(int id) async {
    await request('DELETE', '/api/admin/categories/$id');
  }
}
