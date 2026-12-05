/// Jumlah catatan absensi per status.
class AttendanceCounts {
  const AttendanceCounts({
    this.hadir = 0,
    this.terlambat = 0,
    this.izin = 0,
    this.sakit = 0,
    this.alpa = 0,
  });

  final int hadir;
  final int terlambat;
  final int izin;
  final int sakit;
  final int alpa;

  int get total => hadir + terlambat + izin + sakit + alpa;
}

/// Rekap absensi satu siswa pada rentang laporan.
class StudentAttendanceRow {
  const StudentAttendanceRow({
    required this.userId,
    required this.name,
    required this.nis,
    required this.className,
    required this.accountStatus,
    required this.counts,
    required this.total,
    required this.persenHadir,
  });

  final String userId;
  final String name;
  final String nis;
  final String className;
  final String accountStatus;
  final AttendanceCounts counts;
  final int total;

  /// Persentase hadir + terlambat terhadap seluruh catatan (0-100).
  final double persenHadir;
}

/// Rekap absensi seluruh siswa pada satu tanggal.
class DailyAttendance {
  const DailyAttendance({
    required this.date,
    required this.counts,
    required this.total,
  });

  /// Format YYYY-MM-DD.
  final String date;
  final AttendanceCounts counts;
  final int total;
}

/// Laporan rekap absensi untuk rentang tanggal tertentu.
class AttendanceReport {
  const AttendanceReport({
    required this.from,
    required this.to,
    required this.studentCount,
    required this.summary,
    required this.summaryTotal,
    required this.summaryPersenHadir,
    required this.students,
    required this.daily,
  });

  /// Format YYYY-MM-DD.
  final String from;

  /// Format YYYY-MM-DD.
  final String to;
  final int studentCount;
  final AttendanceCounts summary;
  final int summaryTotal;
  final double summaryPersenHadir;
  final List<StudentAttendanceRow> students;
  final List<DailyAttendance> daily;
}
