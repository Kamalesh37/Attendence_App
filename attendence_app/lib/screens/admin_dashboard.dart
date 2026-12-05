import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../widgets/attendance_pie_chart.dart';
import '../widgets/user_bar_chart.dart';
import '../utils/pdf_downloader_factory.dart';
import '../config/api_config.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final String baseUrl = "${ApiConfig.baseUrl}/api/admin";

  String selectedMonth =
      "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}";

  /* ================= MONTHLY SUMMARY ================= */

  Future<List<dynamic>> _fetchMonthlySummary() async {
    final res = await http.get(
      Uri.parse("$baseUrl/summary/$selectedMonth"),
    );

    if (res.statusCode != 200) {
      throw Exception("Failed to load summary");
    }

    return jsonDecode(res.body);
  }

  /* ================= PDF DOWNLOAD ================= */

  Future<void> _downloadPdf(String month) async {
    final url = "$baseUrl/export/pdf/$month";

    try {
      final downloader = getDownloader(); // ✅ SAFE
      await downloader.download(url, "attendance_$month.pdf");
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("PDF error: $e")),
      );
    }
  }

  /* ================= QUICK OUTS ================= */

  Future<List<dynamic>> _fetchPendingQuickOuts() async {
    final res = await http.get(Uri.parse("$baseUrl/quick-outs"));

    if (res.statusCode != 200) {
      throw Exception("Failed to load quick outs");
    }

    return jsonDecode(res.body);
  }

  Future<void> _approveQuickOut(int attendanceId, bool approve) async {
    await http.post(
      Uri.parse("$baseUrl/approve"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "attendanceId": attendanceId,
        "approve": approve,
      }),
    );

    if (mounted) setState(() {});
  }

  /* ================= HOLIDAY ================= */

  Future<void> _addHoliday() async {
    final controller = TextEditingController();

    final picked = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Holiday"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "YYYY-MM-DD"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text("Add"),
          ),
        ],
      ),
    );

    if (picked == null || picked.isEmpty) return;

    await http.post(
      Uri.parse("$baseUrl/holiday"),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"date": picked}),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Holiday added")),
    );
  }

  /* ================= UI ================= */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: "Download Monthly PDF",
            onPressed: () => _downloadPdf(selectedMonth),
          ),
          IconButton(
            icon: const Icon(Icons.event),
            tooltip: "Add Holiday",
            onPressed: _addHoliday,
          ),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: const [
            TabBar(
              tabs: [
                Tab(text: "Monthly Summary"),
                Tab(text: "Quick Out Approvals"),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _MonthlySummaryTab(),
                  _QuickOutTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ================= MONTHLY SUMMARY TAB ================= */

class _MonthlySummaryTab extends StatelessWidget {
  const _MonthlySummaryTab();

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_AdminDashboardState>()!;

    return FutureBuilder(
      future: state._fetchMonthlySummary(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data as List;

        int present = 0;
        int quickPending = 0;

        for (final row in list) {
          present += (row["present"] ?? 0) as int;
          quickPending += (row["quick_pending"] ?? 0) as int;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AttendancePieChart(
                present: present,
                absent: 0,
                quickPending: quickPending,
                quickApproved: 0,
              ),
              const SizedBox(height: 30),
              const Text(
                "Employee Presence",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              UserBarChart(data: list),
            ],
          ),
        );
      },
    );
  }
}

/* ================= QUICK OUT TAB ================= */

class _QuickOutTab extends StatelessWidget {
  const _QuickOutTab();

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_AdminDashboardState>()!;

    return FutureBuilder(
      future: state._fetchPendingQuickOuts(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data as List;

        if (list.isEmpty) {
          return const Center(child: Text("No pending quick outs 🎉"));
        }

        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) {
            final row = list[i];

            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(row["name"]),
                subtitle: Text(
                  "Date: ${row["date"]}\nReason: ${row["quick_out_reason"]}",
                ),
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () =>
                          state._approveQuickOut(row["id"], true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () =>
                          state._approveQuickOut(row["id"], false),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
