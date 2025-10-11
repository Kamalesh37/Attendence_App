import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:animate_do/animate_do.dart';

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
  String _statusMessage = '';

  // ✅ Office coordinates
  static const double officeLat = 13.065488858069111;
  static const double officeLng = 80.26984706882111;

  // ✅ Backend URL
  final String backendUrl = "http://10.77.10.43:5000/api/attendance/mark";

  @override
  void initState() {
    super.initState();
    _checkDistance();
  }

  Future<void> _checkDistance() async {
    setState(() => _isLoading = true);
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _statusMessage = '❌ Location services are disabled.';
        _isLoading = false;
      });
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _statusMessage = '❌ Location permission denied.';
          _isLoading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _statusMessage =
            '❌ Location permission permanently denied. Enable from settings.';
        _isLoading = false;
      });
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 1,
        ),
      );

      final distanceInMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        officeLat,
        officeLng,
      );

      setState(() {
        _canMarkAttendance = distanceInMeters <= 200.0;
        _statusMessage = _canMarkAttendance
            ? '✅ You are within 200 meters. You can mark attendance.'
            : '❌ Too far from office (${distanceInMeters.toStringAsFixed(2)} m)';
      });
    } catch (e) {
      setState(() => _statusMessage = '⚠️ Error getting location: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAttendance() async {
    setState(() => _isLoading = true);

    try {
      final position = await Geolocator.getCurrentPosition();
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': widget.userId,
          'latitude': position.latitude,
          'longitude': position.longitude,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _statusMessage = data['success'] == true
              ? '✅ Attendance marked successfully!'
              : '❌ ${data['message'] ?? 'Failed to mark attendance'}';
        });
      } else {
        setState(() =>
            _statusMessage = '❌ Server error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() => _statusMessage = '⚠️ Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade50,
      appBar: AppBar(
        title: const Text('User Dashboard'),
        backgroundColor: Colors.deepPurple,
        elevation: 4,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // 🎠 Carousel Header
              FadeInDown(
                duration: const Duration(milliseconds: 600),
                child: CarouselSlider(
                  options: CarouselOptions(
                    height: 180,
                    autoPlay: true,
                    enlargeCenterPage: true,
                    viewportFraction: 0.9,
                    autoPlayInterval: const Duration(seconds: 3),
                  ),
                  items: [
                    _carouselCard(
                      "📍 Smart Attendance",
                      "Mark attendance automatically based on your location.",
                      Colors.deepPurpleAccent,
                    ),
                    _carouselCard(
                      "🕒 Real-time Tracking",
                      "Stay within 200m to mark your attendance instantly.",
                      Colors.purple,
                    ),
                    _carouselCard(
                      "✅ Secure Records",
                      "All attendance data is securely stored in the system.",
                      Colors.indigo,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // 🌈 Animated Status Message
              FadeInUp(
                duration: const Duration(milliseconds: 700),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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
                    child: Center(
                      child: Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // ✨ Buttons with animation
              FadeInUp(
                duration: const Duration(milliseconds: 800),
                child: Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed:
                          (_canMarkAttendance && !_isLoading) ? _markAttendance : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.check_circle_outline,
                          color: Colors.white),
                      label: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Mark Attendance',
                              style: TextStyle(fontSize: 18, color: Colors.white),
                            ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: _checkDistance,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.deepPurple),
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.refresh, color: Colors.deepPurple),
                      label: const Text(
                        'Refresh Location',
                        style:
                            TextStyle(fontSize: 16, color: Colors.deepPurple),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _carouselCard(String title, String subtitle, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.8), color.withValues(alpha: 0.6)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            const SizedBox(height: 10),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
