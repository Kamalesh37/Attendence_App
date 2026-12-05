import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:animate_do/animate_do.dart';
import '../widgets/attendance_pie_user.dart';
import '../config/api_config.dart';

class UserDashboard extends StatefulWidget {
  final int userId;
  final String email;

  const UserDashboard({
    super.key,
    required this.userId,
    required this.email,
  });

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  bool _canMarkAttendance = false;
  bool _isLoading = false;
  String _statusMessage = "Checking your location...";

  static const double officeLat = 12.949629131538778;
  static const double officeLng = 80.13805413068768;

  final String markUrl =
      "${ApiConfig.baseUrl}/api/attendence/mark";
  final String summaryUrl =
      "${ApiConfig.baseUrl}/api/attendence/user-summary";

  @override
  void initState() {
    super.initState();
    _checkDistance();
  }

  /* ---------- SAFE INT PARSER ---------- */
  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  void _msg(String s) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s)));
  }

  /* ---------- LOCATION CHECK ---------- */
  Future<void> _checkDistance() async {
    setState(() => _isLoading = true);

    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(() {
        _statusMessage = "❌ Location services disabled";
        _isLoading = false;
      });
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(() {
        _statusMessage = permission == LocationPermission.deniedForever
            ? "❌ Location permission permanently denied"
            : "❌ Location permission denied";
        _isLoading = false;
      });
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition();
      final dist = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        officeLat,
        officeLng,
      );

      if (!mounted) return;
      setState(() {
        _canMarkAttendance = dist <= 200;
        _statusMessage = _canMarkAttendance
            ? "✅ You are inside office range"
            : "❌ You are ${dist.toStringAsFixed(1)}m away";
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _canMarkAttendance = false;
        _statusMessage = "❌ Unable to get location: $e";
        _isLoading = false;
      });
    }
  }

  /* ---------- QUICK OUT ---------- */
  Future<String?> _askQuickOutReason() async {
    final controller = TextEditingController();

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Quick Out Detected"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter reason",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim()),
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }

  /* ---------- SEND ATTENDANCE ---------- */
  Future<void> _sendAttendance({String? reason}) async {
    try {
      final pos = await Geolocator.getCurrentPosition();

      final res = await http.post(
        Uri.parse(markUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "userId": widget.userId,
          "latitude": pos.latitude,
          "longitude": pos.longitude,
          "quickOutReason": reason,
        }),
      );

      if (res.statusCode != 200) {
        _msg("Server error");
        return;
      }

      final data = jsonDecode(res.body);

      if (data["quickOut"] == true && reason == null) {
        final r = await _askQuickOutReason();
        if (r == null || r.isEmpty) {
          _msg("Reason required");
          return;
        }
        await _sendAttendance(reason: r);
        return;
      }

      if (!mounted) return;
      setState(() {
        _statusMessage = data["success"] == true
            ? "✅ ${data["type"]} marked successfully"
            : "❌ ${data["message"]}";
      });
    } catch (e) {
      if (mounted) _msg("Failed to mark attendance: $e");
    }
  }

  Future<void> _markAttendance() async {
    setState(() => _isLoading = true);
    try {
      await _sendAttendance();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /* ---------- SUMMARY ---------- */
  Future<void> _showSummary() async {
    final res =
        await http.get(Uri.parse("$summaryUrl/${widget.userId}"));

    if (res.statusCode != 200) {
      _msg("Failed to load summary");
      return;
    }

    final d = jsonDecode(res.body);

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              "My Attendance Summary",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            AttendancePieChart(
              present: _toInt(d["present"]),
              absent: _toInt(d["absent"]),
              holidays: _toInt(d["holidays"]),
              quickPending: _toInt(d["quickoutpending"]),
            ),

            const SizedBox(height: 20),
            _summaryRow("Total Days", _toInt(d["totaldays"])),
            _summaryRow("Present", _toInt(d["present"])),
            _summaryRow(
                "Quick Out (Pending)", _toInt(d["quickoutpending"])),
            _summaryRow(
                "Quick Out (Approved)", _toInt(d["quickoutapproved"])),
            _summaryRow("Holidays", _toInt(d["holidays"])),
            _summaryRow("Absent", _toInt(d["absent"])),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value.toString(),
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /* ---------- UI ---------- */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50,
      appBar: AppBar(
        title: const Text("User Dashboard"),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            FadeInDown(
              child: CarouselSlider(
                options: CarouselOptions(
                  height: 180,
                  autoPlay: true,
                  enlargeCenterPage: true,
                ),
                items: [
                  _infoCard("📍 Location Based",
                      "Attendance works only inside office"),
                  _infoCard("🧑 Face Auth Ready",
                      "Biometric login & verification"),
                  _infoCard("🕒 Time Tracking",
                      "IN / OUT automatically tracked"),
                ],
              ),
            ),
            const SizedBox(height: 30),
            FadeInUp(child: _statusCard()),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed:
                  (_canMarkAttendance && !_isLoading) ? _markAttendance : null,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text("Mark Attendance"),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _checkDistance,
              icon: const Icon(Icons.refresh),
              label: const Text("Refresh Location"),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _showSummary,
              icon: const Icon(Icons.bar_chart),
              label: const Text("View My Attendance Summary"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: _canMarkAttendance
                ? [Colors.green.shade300, Colors.green.shade600]
                : [Colors.red.shade300, Colors.red.shade600],
          ),
        ),
        child: Text(
          _statusMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ),
    );
  }

  Widget _infoCard(String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade300, Colors.deepPurple.shade600],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(title,
                style: const TextStyle(fontSize: 22, color: Colors.white)),
            const SizedBox(height: 10),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
