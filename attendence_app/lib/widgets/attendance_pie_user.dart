import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class AttendancePieChart extends StatelessWidget {
  final int present;
  final int absent;
  final int holidays;
  final int quickPending;

  const AttendancePieChart({
    super.key,
    required this.present,
    required this.absent,
    required this.holidays,
    required this.quickPending,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: 45,
          sectionsSpace: 3,
          sections: [
            _section("Present", present, Colors.green),
            _section("Absent", absent, Colors.red),
            _section("Holiday", holidays, Colors.blue),
            if (quickPending > 0)
              _section("Quick Out", quickPending, Colors.orange),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _section(String label, int value, Color color) {
    return PieChartSectionData(
      value: value.toDouble(),
      color: color,
      title: "$value",
      radius: 60,
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
