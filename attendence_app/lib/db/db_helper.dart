import 'dart:convert';
import 'package:http/http.dart' as http;

class DBHelper {
  static const String baseUrl = "http://10.77.10.43:5000/api/users";
  static const String baseUr = "http://10.77.10.43:5000/api/attendence";

  // Signup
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
    } else {
      throw Exception('Failed to signup: ${res.body}');
    }
  }

  // Get all users
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final res = await http.get(Uri.parse(baseUrl));
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    } else {
      throw Exception('Failed to fetch users');
    }
  }

  // Check if email exists
  Future<bool> emailExists(String email) async {
    final users = await getAllUsers();
    return users.any((user) => user['email'] == email);
  }

  // Authenticate user
  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    final users = await getAllUsers();
    try {
      return users.firstWhere(
          (user) => user['email'] == email && user['password'] == password);
    } catch (_) {
      return null;
    }
  }

  // Mark attendance
  Future<bool> markAttendance(int userId, double latitude, double longitude) async {
    final res = await http.post(
      Uri.parse("$baseUr/mark"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'latitude': latitude,
        'longitude': longitude,
      }),
    );

    return res.statusCode == 200;
  }
}
