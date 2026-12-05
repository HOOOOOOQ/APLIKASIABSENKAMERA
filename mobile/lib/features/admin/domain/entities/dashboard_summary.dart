import 'attendance_report.dart';
import 'audit_log.dart';

/// Jumlah akun per status & role.
class UserStats {
  const UserStats({
    required this.total,
    this.byStatus = const <String, int>{},
    this.byRole = const <String, int>{},
  });

  final int total;
  final Map<String, int> byStatus;
  final Map<String, int> byRole;

  int get pending => byStatus['pending'] ?? 0;

  int get active => byStatus['active'] ?? 0;
}

/// Ringkasan dashboard admin tingkat sekolah.
class DashboardSummary {
  const DashboardSummary({
    required this.today,
    required this.users,
    required this.classes,
    required this.subjects,
    required this.attendanceToday,
    required this.recentAudit,
  });

  /// Format YYYY-MM-DD.
  final String today;
  final UserStats users;
  final int classes;
  final int subjects;
  final AttendanceCounts attendanceToday;
  final List<AuditLog> recentAudit;
}
