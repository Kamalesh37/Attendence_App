import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class AttendancePieChart extends StatelessWidget {
  final int present;
  final int absent;
  final int quickPending;
  final int quickApproved;

  const AttendancePieChart({
    super.key,
    required this.present,
    required this.absent,
    required this.quickPending,
    required this.quickApproved,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: PieChart(
        PieChartData(
          sectionsSpace: 3,
          centerSpaceRadius: 40,
          sections: [
            _section("Present", present, Colors.green),
            _section("Absent", absent, Colors.red),
            _section("Quick Pending", quickPending, Colors.orange),
            _section("Quick Approved", quickApproved, Colors.blue),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _section(
      String title, int value, Color color) {
    return PieChartSectionData(
      value: value.toDouble(),
      title: "$value\n$title",
      radius: 60,
      color: color,
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }
}
