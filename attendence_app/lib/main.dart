import 'package:flutter/material.dart';
import 'config/api_config.dart';
import 'screens/home_screen.dart';
import 'screens/admin_dashboard.dart'; // 👈 import admin dashboard

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // 👇 Example variable — you’d normally get this from login API or saved session
  String userRole = "user"; // can be "user" or "admin"

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  // 🧠 Normally you’d fetch this from SharedPreferences or secure storage
  void _checkUserRole() async {
    // Example: simulate login data load
    await Future.delayed(const Duration(seconds: 1));

    // Example role check logic
    if (userRole == "admin") {
      // Navigate to Admin Dashboard
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Role Based App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(), // Default screen if user is not admin
    );
  }
}
