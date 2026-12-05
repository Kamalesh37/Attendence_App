import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class DBHelper {
  static const String baseUrl = "${ApiConfig.baseUrl}/api/users/";
  static const String attendanceUrl = "${ApiConfig.baseUrl}/api/attendence/";

  Future<Map<String, dynamic>> insertUser({
    required String name,
    required String email,
    required String password,
    String role = "user",
  }) async {
    final res = await http
        .post(
          Uri.parse(baseUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
            'role': role,
          }),
        )
        .timeout(ApiConfig.requestTimeout);

    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (res.statusCode == 200 && body != null && body['success'] == true) {
      return body;
    }

    final reason = body?['message'] ?? body?['error'];
    throw Exception(
      reason != null
          ? "Signup failed: $reason"
          : "Signup failed (HTTP ${res.statusCode})",
    );
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    final res = await http
        .post(
          Uri.parse("${baseUrl}login"),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({"email": email, "password": password}),
        )
        .timeout(ApiConfig.requestTimeout);

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    return null;
  }

  Future<Map<String, dynamic>> getUserSummary(int userId) async {
    final res = await http
        .get(
          Uri.parse("${attendanceUrl}user-summary/$userId"),
        )
        .timeout(ApiConfig.requestTimeout);

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    throw Exception("Failed to load summary");
  }
}