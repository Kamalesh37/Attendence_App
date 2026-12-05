import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class QuickOutApprovalPage extends StatefulWidget {
  const QuickOutApprovalPage({super.key});

  @override
  State<QuickOutApprovalPage> createState() => _QuickOutApprovalPageState();
}

class _QuickOutApprovalPageState extends State<QuickOutApprovalPage> {
  final String baseUrl = "${ApiConfig.baseUrl}/api/admin";
  bool _loading = true;
  List<dynamic> _requests = [];

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    final res = await http.get(Uri.parse("$baseUrl/quick-outs"));
    setState(() {
      _requests = jsonDecode(res.body);
      _loading = false;
    });
  }

  Future<void> _approve(int id, bool approve) async {
    await http.post(
      Uri.parse("$baseUrl/approve"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "attendanceId": id,
        "approve": approve,
      }),
    );
    _fetchRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quick-Out Approvals")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _requests.isEmpty
              ? const Center(child: Text("No pending requests 🎉"))
              : ListView.builder(
                  itemCount: _requests.length,
                  itemBuilder: (context, i) {
                    final r = _requests[i];
                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: ListTile(
                        title: Text(r["name"]),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Date: ${r["date"]}"),
                            Text("Reason: ${r["quick_out_reason"]}"),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check, color: Colors.green),
                              onPressed: () => _approve(r["id"], true),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => _approve(r["id"], false),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
