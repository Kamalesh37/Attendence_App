import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart'; // ✅ Add in pubspec.yaml

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  bool _isLoading = false;
  List<dynamic> attendanceData = [];
  String currentMonth = "2025-10";

  final Map<String, String> monthLabels = {
    "2025-01": "January 2025",
    "2025-02": "February 2025",
    "2025-03": "March 2025",
    "2025-04": "April 2025",
    "2025-05": "May 2025",
    "2025-06": "June 2025",
    "2025-07": "July 2025",
    "2025-08": "August 2025",
    "2025-09": "September 2025",
    "2025-10": "October 2025",
    "2025-11": "November 2025",
    "2025-12": "December 2025",
  };

  @override
  void initState() {
    super.initState();
    fetchMonthlySummary();
  }

  Future<void> fetchMonthlySummary() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final response = await http.get(
        Uri.parse("http://10.77.10.43:5000/api/attendance/summary/$currentMonth"),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["success"] == true && data["summary"] != null) {
          setState(() => attendanceData = data["summary"]);
        } else {
          setState(() => attendanceData = []);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("No data available")),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to load summary: ${response.statusCode}")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // ✅ Month Picker Dropdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Select Month:",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                DropdownButton<String>(
                  value: currentMonth,
                  items: monthLabels.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => currentMonth = value);
                      fetchMonthlySummary(); // ✅ Auto-refresh
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ✅ Responsive layout — Row for wide screens, Column for small screens
            Expanded(
              child: isSmall
                  ? Column(
                      children: [
                        Expanded(flex: 3, child: _buildChartSection()),
                        const SizedBox(height: 16),
                        Expanded(flex: 4, child: _buildTableSection()),
                      ],
                    )
                  : Row(
                      children: [
                        // Chart section (left)
                        Expanded(flex: 3, child: _buildChartSection()),

                        const SizedBox(width: 24),

                        // Scrollable Table section (right)
                        Expanded(flex: 5, child: _buildTableSection()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// ✅ Chart Widget
  Widget _buildChartSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: attendanceData.isEmpty
          ? const Center(child: Text("No chart data"))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: attendanceData.length * 80.0,
                child: BarChart(
                  BarChartData(
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) =>
                              Text("${value.toInt()}%"),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            int index = value.toInt();
                            if (index < 0 || index >= attendanceData.length) {
                              return const SizedBox();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                attendanceData[index]["name"].toString(),
                                style: const TextStyle(fontSize: 10),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(attendanceData.length, (index) {
                      final user = attendanceData[index];
                      final double percent = double.tryParse(
                              user["attendancePercent"].toString()) ??
                          0.0;
                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: percent,
                            color: Colors.deepPurple,
                            width: 16,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
    );
  }

  /// ✅ Table Widget
  Widget _buildTableSection() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (attendanceData.isEmpty) return const Center(child: Text("No data available"));

    return Container(
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(8),
      child: Scrollbar(
        thumbVisibility: true,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 20,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 56,
              headingRowColor:
                  WidgetStateProperty.all(Colors.deepPurple.shade100),
              columns: const [
                DataColumn(label: Text("User ID")),
                DataColumn(label: Text("Name")),
                DataColumn(label: Text("Email")),
                DataColumn(label: Text("Total Days")),
                DataColumn(label: Text("Attended")),
                DataColumn(label: Text("Attendance %")),
              ],
              rows: attendanceData.map((user) {
                return DataRow(cells: [
                  DataCell(Text(user["userId"].toString())),
                  DataCell(SizedBox(
                    width: 120,
                    child: Text(user["name"] ?? "",
                        overflow: TextOverflow.ellipsis),
                  )),
                  DataCell(SizedBox(
                    width: 200,
                    child: Text(user["email"] ?? "",
                        overflow: TextOverflow.ellipsis),
                  )),
                  DataCell(Text(user["totalWorkingDays"].toString())),
                  DataCell(Text(user["attendedDays"].toString())),
                  DataCell(Text("${user["attendancePercent"]}%")),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
