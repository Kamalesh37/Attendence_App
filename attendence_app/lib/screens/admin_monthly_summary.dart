import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class AdminMonthlySummaryPage extends StatelessWidget {
  const AdminMonthlySummaryPage({super.key});

  Future<List<dynamic>> fetch(String month) async {
    final res = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/api/admin/summary/$month"),
    );
    return jsonDecode(res.body);
  }

  @override
  Widget build(BuildContext context) {
    final month = DateTime.now().toString().substring(0, 7);

    return Scaffold(
      appBar: AppBar(title: const Text("Monthly Summary")),
      body: FutureBuilder(
        future: fetch(month),
        builder: (_, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final list = snapshot.data as List;

          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final u = list[i];
              return ListTile(
                title: Text(u["name"]),
                subtitle: Text("Present: ${u["present"]} | Pending: ${u["quick_pending"]}"),
              );
            },
          );
        },
      ),
    );
  }
}
