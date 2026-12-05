import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class AdminHolidaysPage extends StatefulWidget {
  const AdminHolidaysPage({super.key});

  @override
  State<AdminHolidaysPage> createState() => _AdminHolidaysPageState();
}

class _AdminHolidaysPageState extends State<AdminHolidaysPage> {
  final dateCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  Future<void> save() async {
    await http.post(
      Uri.parse("${ApiConfig.baseUrl}/api/admin/holiday"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "date": dateCtrl.text,
        "description": descCtrl.text,
      }),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Holiday added")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Holidays")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: "YYYY-MM-DD")),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: "Description")),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: save, child: const Text("Add Holiday")),
          ],
        ),
      ),
    );
  }
}
