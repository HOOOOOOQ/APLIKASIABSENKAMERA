import '../../domain/entities/attendance_report.dart';
import '../../domain/entities/audit_log.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/paginated.dart';

/// Membaca angka dari JSON (number atau string).
int readInt(Object? value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Membaca angka desimal dari JSON (number atau string).
double readDouble(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

DateTime? readDateTime(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

Map<String, int> readIntMap(Object? value) {
  if (value is! Map) return const <String, int>{};
  return <String, int>{
    for (final entry in value.entries)
      if (entry.key is String) entry.key as String: readInt(entry.value),
  };
}

Map<String, dynamic>? _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

List<Map<String, dynamic>> _asMapList(Object? value) => value is List
    ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
    : const <Map<String, dynamic>>[];

/// Membaca amplop berhalaman `{items, page, limit, total, totalPages}`.
Paginated<T> paginatedFromJson<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic>) itemFromJson,
) {
  return Paginated<T>(
    items: _asMapList(json['items']).map(itemFromJson).toList(),
    page: readInt(json['page'], 1),
    limit: readInt(json['limit'], 20),
    total: readInt(json['total']),
    totalPages: readInt(json['totalPages'], 1),
  );
}

class AuditLogModel extends AuditLog {
  const AuditLogModel({
    required super.id,
    required super.action,
    required super.createdAt,
    super.actorId,
    super.actorName,
    super.actorRole,
    super.targetType,
    super.targetId,
    super.targetLabel,
    super.metadata,
    super.ipAddress,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) => AuditLogModel(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        action: json['action'] as String? ?? '',
        createdAt: readDateTime(json['createdAt']) ?? DateTime(1970),
        actorId: json['actorId']?.toString(),
        actorName: json['actorName'] as String?,
        actorRole: json['actorRole'] as String?,
        targetType: json['targetType'] as String?,
        targetId: json['targetId']?.toString(),
        targetLabel: json['targetLabel'] as String?,
        metadata: _asMap(json['metadata']),
        ipAddress: json['ipAddress'] as String?,
      );
}

class AttendanceCountsModel extends AttendanceCounts {
  const AttendanceCountsModel({
    super.hadir,
    super.terlambat,
    super.izin,
    super.sakit,
    super.alpa,
  });

  factory AttendanceCountsModel.fromJson(Map<String, dynamic> json) =>
      AttendanceCountsModel(
        hadir: readInt(json['hadir']),
        terlambat: readInt(json['terlambat']),
        izin: readInt(json['izin']),
        sakit: readInt(json['sakit']),
        alpa: readInt(json['alpa']),
      );
}

class StudentAttendanceRowModel extends StudentAttendanceRow {
  const StudentAttendanceRowModel({
    required super.userId,
    required super.name,
    required super.nis,
    required super.className,
    required super.accountStatus,
    required super.counts,
    required super.total,
    required super.persenHadir,
  });

  factory StudentAttendanceRowModel.fromJson(Map<String, dynamic> json) =>
      StudentAttendanceRowModel(
        userId: (json['userId'] ?? '').toString(),
        name: json['name'] as String? ?? '',
        nis: json['nis'] as String? ?? '',
        className: json['className'] as String? ?? '-',
        accountStatus: json['accountStatus'] as String? ?? '',
        counts: AttendanceCountsModel.fromJson(json),
        total: readInt(json['total']),
        persenHadir: readDouble(json['persenHadir']),
      );
}

class DailyAttendanceModel extends DailyAttendance {
  const DailyAttendanceModel({
    required super.date,
    required super.counts,
    required super.total,
  });

  factory DailyAttendanceModel.fromJson(Map<String, dynamic> json) =>
      DailyAttendanceModel(
        date: json['date'] as String? ?? '',
        counts: AttendanceCountsModel.fromJson(json),
        total: readInt(json['total']),
      );
}

class AttendanceReportModel extends AttendanceReport {
  const AttendanceReportModel({
    required super.from,
    required super.to,
    required super.studentCount,
    required super.summary,
    required super.summaryTotal,
    required super.summaryPersenHadir,
    required super.students,
    required super.daily,
  });

  factory AttendanceReportModel.fromJson(Map<String, dynamic> json) {
    final range = _asMap(json['range']);
    final summary = _asMap(json['summary']);
    return AttendanceReportModel(
      from: range?['from'] as String? ?? '',
      to: range?['to'] as String? ?? '',
      studentCount: readInt(json['studentCount']),
      summary: summary == null
          ? const AttendanceCountsModel()
          : AttendanceCountsModel.fromJson(summary),
      summaryTotal: readInt(summary?['total']),
      summaryPersenHadir: readDouble(summary?['persenHadir']),
      students: _asMapList(json['students'])
          .map(StudentAttendanceRowModel.fromJson)
          .toList(),
      daily: _asMapList(json['daily']).map(DailyAttendanceModel.fromJson).toList(),
    );
  }
}

class UserStatsModel extends UserStats {
  const UserStatsModel({
    required super.total,
    super.byStatus,
    super.byRole,
  });

  factory UserStatsModel.fromJson(Map<String, dynamic> json) => UserStatsModel(
        total: readInt(json['total']),
        byStatus: readIntMap(json['byStatus']),
        byRole: readIntMap(json['byRole']),
      );
}

class DashboardModel extends DashboardSummary {
  const DashboardModel({
    required super.today,
    required super.users,
    required super.classes,
    required super.subjects,
    required super.attendanceToday,
    required super.recentAudit,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final users = _asMap(json['users']);
    final attendance = _asMap(json['attendanceToday']);
    return DashboardModel(
      today: json['today'] as String? ?? '',
      users: users == null
          ? const UserStatsModel(total: 0)
          : UserStatsModel.fromJson(users),
      classes: readInt(json['classes']),
      subjects: readInt(json['subjects']),
      attendanceToday: attendance == null
          ? const AttendanceCountsModel()
          : AttendanceCountsModel.fromJson(attendance),
      recentAudit:
          _asMapList(json['recentAudit']).map(AuditLogModel.fromJson).toList(),
    );
  }
}
