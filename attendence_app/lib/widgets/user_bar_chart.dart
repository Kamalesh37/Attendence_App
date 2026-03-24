import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class UserBarChart extends StatelessWidget {
  final List<dynamic> data;

  const UserBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: BarChart(
        BarChartData(
          barGroups: _bars(),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= data.length) return const SizedBox();
                  return Text(
                    data[index]["name"],
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true),
            ),
          ),
        ),
      ),
    );
  }

  List<BarChartGroupData> _bars() {
    return List.generate(data.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: (data[i]["present"] ?? 0).toDouble(),
            color: Colors.deepPurple,
            width: 16,
          ),
        ],
      );
    });
  }
}
