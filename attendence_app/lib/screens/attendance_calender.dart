import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class AttendanceCalendar extends StatelessWidget {
  final Map<DateTime, String> statusMap;

  const AttendanceCalendar({super.key, required this.statusMap});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Attendance Calendar")),
      body: TableCalendar(
        focusedDay: DateTime.now(),
        firstDay: DateTime.utc(2020),
        lastDay: DateTime.utc(2030),
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, _) {
            final status = statusMap[day];
            if (status == null) return null;

            Color color = switch (status) {
              "PRESENT" => Colors.green,
              "ABSENT" => Colors.red,
              "HOLIDAY" => Colors.blue,
              _ => Colors.orange,
            };

            return Container(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Center(child: Text("${day.day}")),
            );
          },
        ),
      ),
    );
  }
}
