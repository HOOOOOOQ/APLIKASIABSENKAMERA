import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../auth/data/models/user_model.dart';
import '../../domain/entities/paginated.dart';
import '../models/admin_models.dart';

/// Kontrak sumber data remote fitur admin.
abstract class AdminRemoteDataSource {
  Future<Paginated<UserModel>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  });

  Future<UserModel> getUser(String id);

  Future<UserModel> changeUserStatus(
    String id, {
    required String action,
    String? reason,
    String? role,
    String? classId,
    String? title,
  });

  Future<Paginated<AuditLogModel>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  });

  Future<List<String>> getAuditActions();

  Future<AttendanceReportModel> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  });

  Future<DashboardModel> getDashboard();
}

/// Implementasi berbasis Dio. Semua error Dio dikonversi ke [AppException].
class DioAdminRemoteDataSource implements AdminRemoteDataSource {
  DioAdminRemoteDataSource(this._dio);

  final Dio _dio;

  @override
  Future<Paginated<UserModel>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  }) =>
      _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/users',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (role != null && role.isNotEmpty) 'role': role,
            if (status != null && status.isNotEmpty) 'status': status,
            if (search != null && search.isNotEmpty) 'search': search,
          },
        );
        return paginatedFromJson(_unwrap(response), UserModel.fromJson);
      });

  @override
  Future<UserModel> getUser(String id) => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/users/$id');
        return UserModel.fromJson(
          _unwrap(response)['user'] as Map<String, dynamic>,
        );
      });

  @override
  Future<UserModel> changeUserStatus(
    String id, {
    required String action,
    String? reason,
    String? role,
    String? classId,
    String? title,
  }) =>
      _guard(() async {
        // Field opsional hanya dikirim bila diisi (server menolak nilai
        // kosong untuk role/kelas).
        final data = <String, dynamic>{'action': action};
        if (reason != null && reason.isNotEmpty) data['reason'] = reason;
        if (role != null) data['role'] = role;
        if (classId != null) data['classId'] = classId;
        if (title != null) data['title'] = title;

        final response = await _dio.patch<Map<String, dynamic>>(
          '/users/$id/status',
          data: data,
        );
        return UserModel.fromJson(
          _unwrap(response)['user'] as Map<String, dynamic>,
        );
      });

  @override
  Future<Paginated<AuditLogModel>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  }) =>
      _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/audit-logs',
          queryParameters: <String, dynamic>{
            'page': page,
            'limit': limit,
            if (action != null && action.isNotEmpty) 'action': action,
            if (targetType != null && targetType.isNotEmpty)
              'targetType': targetType,
            if (from != null && from.isNotEmpty) 'from': from,
            if (to != null && to.isNotEmpty) 'to': to,
          },
        );
        return paginatedFromJson(_unwrap(response), AuditLogModel.fromJson);
      });

  @override
  Future<List<String>> getAuditActions() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/audit-logs/actions');
        final actions = _unwrap(response)['actions'];
        if (actions is! List) return const <String>[];
        return actions.whereType<String>().toList();
      });

  @override
  Future<AttendanceReportModel> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  }) =>
      _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/reports/attendance',
          queryParameters: <String, dynamic>{
            if (from != null && from.isNotEmpty) 'from': from,
            if (to != null && to.isNotEmpty) 'to': to,
            if (classId != null && classId.isNotEmpty) 'classId': classId,
          },
        );
        return AttendanceReportModel.fromJson(_unwrap(response));
      });

  @override
  Future<DashboardModel> getDashboard() => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/reports/dashboard');
        return DashboardModel.fromJson(_unwrap(response));
      });

  /// Membuka amplop `{ success, data }` dari backend.
  Map<String, dynamic> _unwrap(Response<Map<String, dynamic>> response) {
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) return data;
    throw const ServerException(
      'Format respons server tidak dikenali.',
      code: 'BAD_RESPONSE',
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
