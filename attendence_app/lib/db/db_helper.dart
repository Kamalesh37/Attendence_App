import 'dart:convert';
import 'package:http/http.dart' as http;

class DBHelper {
  static const String baseUrl = "http://192.168.29.133:5000/api/users/";
  static const String attendanceUrl = "http://192.168.29.133:5000/api/attendence/";

  Future<Map<String, dynamic>> insertUser({
    required String name,
    required String email,
    required String password,
    String role = "user",
  }) async {
    final res = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'role': role,
      }),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    throw Exception("Signup failed");
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    final res = await http.post(
      Uri.parse("${baseUrl}login"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"email": email, "password": password}),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    return null;
  }

  Future<Map<String, dynamic>> getUserSummary(int userId) async {
    final res = await http.get(
      Uri.parse("${attendanceUrl}user-summary/$userId"),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    throw Exception("Failed to load summary");
  }
}
