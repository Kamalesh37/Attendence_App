class AttendanceSummary {
  final int userId;
  final String userName;
  final int daysAttended;
  final int totalDays;

  double get attendancePercentage =>
      totalDays == 0 ? 0 : (daysAttended / totalDays) * 100;

  AttendanceSummary({
    required this.userId,
    required this.userName,
    required this.daysAttended,
    required this.totalDays,
  });

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      userId: json['userId'],
      userName: json['userName'],
      daysAttended: json['daysAttended'],
      totalDays: json['totalDays'],
    );
  }
}
