import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/attendance_report.dart';
import '../../domain/entities/audit_log.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/export_file.dart';
import '../../domain/entities/import_summary.dart';
import '../../domain/entities/paginated.dart';
import '../../domain/entities/user_status_action.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

/// Implementasi repository admin: semua exception dipetakan menjadi [Failure].
class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<Paginated<User>>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  }) =>
      _run(
        () => _remote.getUsers(
          page: page,
          limit: limit,
          role: role,
          status: status,
          search: search,
        ),
      );

  @override
  Future<Result<User>> getUser(String id) => _run(() => _remote.getUser(id));

  @override
  Future<Result<User>> changeUserStatus(
    String id, {
    required UserStatusAction action,
    String? reason,
    UserRole? role,
    String? classId,
    String? title,
  }) =>
      _run(
        () => _remote.changeUserStatus(
          id,
          action: action.value,
          reason: reason,
          role: role?.value,
          classId: classId,
          title: title,
        ),
      );

  @override
  Future<Result<Paginated<AuditLog>>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  }) =>
      _run(
        () => _remote.getAuditLogs(
          page: page,
          limit: limit,
          action: action,
          targetType: targetType,
          from: from,
          to: to,
        ),
      );

  @override
  Future<Result<List<String>>> getAuditActions() =>
      _run(_remote.getAuditActions);

  @override
  Future<Result<AttendanceReport>> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  }) =>
      _run(
        () => _remote.getAttendanceReport(from: from, to: to, classId: classId),
      );

  @override
  Future<Result<DashboardSummary>> getDashboard() =>
      _run(_remote.getDashboard);

  @override
  Future<Result<ExportFile>> exportUsers({
    String? role,
    String? status,
    String? search,
  }) =>
      _run(
        () => _remote.exportUsers(role: role, status: status, search: search),
      );

  @override
  Future<Result<ExportFile>> downloadUserImportTemplate() =>
      _run(_remote.downloadUserImportTemplate);

  @override
  Future<Result<ImportSummary>> importUsers({
    required Uint8List bytes,
    required String fileName,
  }) =>
      _run(() => _remote.importUsers(bytes: bytes, fileName: fileName));

  @override
  Future<Result<ExportFile>> exportAttendanceReport({
    String? from,
    String? to,
    String? classId,
    String format = 'xlsx',
  }) =>
      _run(
        () => _remote.exportAttendanceReport(
          from: from,
          to: to,
          classId: classId,
          format: format,
        ),
      );

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on Object catch (error) {
      return FailureResult(mapExceptionToFailure(error));
    }
  }
}
