import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/attendance_summary.dart';
import '../config/api_config.dart';

class AdminService {
  final String baseUrl = "${ApiConfig.baseUrl}/api/admin";

  Future<List<AttendanceSummary>> fetchAttendanceSummary(int month, int year) async {
    final url = Uri.parse('$baseUrl/attendance-summary/$month/$year');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      return data.map((e) => AttendanceSummary.fromJson(e)).toList();
    } else {
      throw Exception("Failed to load attendance summary");
    }
  }
}
