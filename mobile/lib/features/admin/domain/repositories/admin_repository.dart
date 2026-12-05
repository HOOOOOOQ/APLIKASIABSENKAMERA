import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../entities/attendance_report.dart';
import '../entities/audit_log.dart';
import '../entities/dashboard_summary.dart';
import '../entities/export_file.dart';
import '../entities/import_summary.dart';
import '../entities/paginated.dart';
import '../entities/user_status_action.dart';

/// Kontrak repository fitur admin (domain).
abstract class AdminRepository {
  /// Daftar akun dengan filter status / role / pencarian.
  Future<Result<Paginated<User>>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  });

  Future<Result<User>> getUser(String id);

  /// Menyetujui / menolak / menangguhkan / mengaktifkan akun.
  Future<Result<User>> changeUserStatus(
    String id, {
    required UserStatusAction action,
    String? reason,
    UserRole? role,
    String? classId,
    String? title,
  });

  /// Daftar audit log (terbaru lebih dulu).
  Future<Result<Paginated<AuditLog>>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  });

  /// Daftar action unik — untuk mengisi filter di UI.
  Future<Result<List<String>>> getAuditActions();

  /// Rekap absensi untuk rentang tanggal (bawaan server: 7 hari terakhir).
  Future<Result<AttendanceReport>> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  });

  /// Ringkasan dashboard sekolah (khusus role tingkat sekolah).
  Future<Result<DashboardSummary>> getDashboard();

  /// Unduh daftar akun sebagai .xlsx (filter mengikuti daftar di layar).
  Future<Result<ExportFile>> exportUsers({
    String? role,
    String? status,
    String? search,
  });

  /// Unduh template kosong untuk impor akun (.xlsx).
  Future<Result<ExportFile>> downloadUserImportTemplate();

  /// Unggah file .xlsx untuk membuat/memperbarui akun.
  Future<Result<ImportSummary>> importUsers({
    required Uint8List bytes,
    required String fileName,
  });

  /// Unduh rekap absensi sebagai .xlsx atau .pdf.
  Future<Result<ExportFile>> exportAttendanceReport({
    String? from,
    String? to,
    String? classId,
    String format = 'xlsx',
  });
}
