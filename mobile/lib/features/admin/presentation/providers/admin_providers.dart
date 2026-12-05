import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/admin_remote_data_source.dart';
import '../../data/repositories/admin_repository_impl.dart';
import '../../domain/entities/attendance_report.dart';
import '../../domain/entities/audit_log.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/paginated.dart';
import '../../domain/permissions.dart';
import '../../domain/repositories/admin_repository.dart';

// ---------------------------------------------------------------- Data layer
final adminRemoteDataSourceProvider = Provider<AdminRemoteDataSource>(
  (ref) => DioAdminRemoteDataSource(ref.watch(dioProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider)),
);

// ------------------------------------------------------------------ Akses
/// Permission milik pengguna yang sedang login.
final currentPermissionsProvider = Provider<Set<String>>((ref) {
  final user = ref.watch(authControllerProvider.select((state) => state.user));
  return user == null ? const <String>{} : RolePermissions.of(user.role);
});

/// Apakah pengguna yang sedang login boleh membuka panel admin?
final canOpenAdminProvider = Provider<bool>((ref) {
  final user = ref.watch(authControllerProvider.select((state) => state.user));
  return user != null && AdminAccess.canOpen(user.role);
});

// ------------------------------------------------------------- Daftar user
/// Filter daftar akun. String kosong berarti "semua".
@immutable
class UserListQuery {
  const UserListQuery({
    this.status = '',
    this.role = '',
    this.search = '',
    this.page = 1,
  });

  final String status;
  final String role;
  final String search;
  final int page;

  UserListQuery copyWith({
    String? status,
    String? role,
    String? search,
    int? page,
  }) =>
      UserListQuery(
        status: status ?? this.status,
        role: role ?? this.role,
        search: search ?? this.search,
        page: page ?? this.page,
      );
}

class UserListFilter extends StateNotifier<UserListQuery> {
  UserListFilter() : super(const UserListQuery());

  void setStatus(String status) =>
      state = state.copyWith(status: status, page: 1);

  void setRole(String role) => state = state.copyWith(role: role, page: 1);

  void setSearch(String search) =>
      state = state.copyWith(search: search, page: 1);

  void setPage(int page) => state = state.copyWith(page: page);

  void reset() => state = const UserListQuery();
}

final userListFilterProvider =
    StateNotifierProvider<UserListFilter, UserListQuery>(
  (ref) => UserListFilter(),
);

final userListProvider = FutureProvider.autoDispose<Paginated<User>>(
  (ref) async {
    final query = ref.watch(userListFilterProvider);
    final search = query.search.trim();
    final result = await ref.watch(adminRepositoryProvider).getUsers(
          page: query.page,
          role: query.role.isEmpty ? null : query.role,
          status: query.status.isEmpty ? null : query.status,
          search: search.isEmpty ? null : search,
        );
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);

// --------------------------------------------------------------- Audit log
@immutable
class AuditLogQuery {
  const AuditLogQuery({this.action = '', this.page = 1});

  final String action;
  final int page;

  AuditLogQuery copyWith({String? action, int? page}) => AuditLogQuery(
        action: action ?? this.action,
        page: page ?? this.page,
      );
}

class AuditLogFilter extends StateNotifier<AuditLogQuery> {
  AuditLogFilter() : super(const AuditLogQuery());

  void setAction(String action) =>
      state = state.copyWith(action: action, page: 1);

  void setPage(int page) => state = state.copyWith(page: page);
}

final auditLogFilterProvider =
    StateNotifierProvider<AuditLogFilter, AuditLogQuery>(
  (ref) => AuditLogFilter(),
);

final auditActionsProvider = FutureProvider.autoDispose<List<String>>(
  (ref) async {
    final result = await ref.watch(adminRepositoryProvider).getAuditActions();
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);

final auditLogsProvider = FutureProvider.autoDispose<Paginated<AuditLog>>(
  (ref) async {
    final query = ref.watch(auditLogFilterProvider);
    final result = await ref.watch(adminRepositoryProvider).getAuditLogs(
          page: query.page,
          action: query.action.isEmpty ? null : query.action,
        );
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);

// ----------------------------------------------------------------- Laporan
@immutable
class ReportQuery {
  const ReportQuery({required this.from, required this.to});

  /// Rentang bawaan: 7 hari terakhir (sama dengan bawaan server).
  factory ReportQuery.lastDays(int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return ReportQuery(
      from: today.subtract(Duration(days: days - 1)),
      to: today,
    );
  }

  final DateTime from;
  final DateTime to;

  ReportQuery copyWith({DateTime? from, DateTime? to}) => ReportQuery(
        from: from ?? this.from,
        to: to ?? this.to,
      );
}

class ReportFilter extends StateNotifier<ReportQuery> {
  ReportFilter() : super(ReportQuery.lastDays(7));

  void setRange(DateTime from, DateTime to) =>
      state = ReportQuery(from: from, to: to);
}

final reportFilterProvider =
    StateNotifierProvider<ReportFilter, ReportQuery>((ref) => ReportFilter());

final attendanceReportProvider = FutureProvider.autoDispose<AttendanceReport>(
  (ref) async {
    final query = ref.watch(reportFilterProvider);
    final result = await ref.watch(adminRepositoryProvider).getAttendanceReport(
          from: Formatters.isoDate(query.from),
          to: Formatters.isoDate(query.to),
        );
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);

final dashboardProvider = FutureProvider.autoDispose<DashboardSummary>(
  (ref) async {
    final result = await ref.watch(adminRepositoryProvider).getDashboard();
    return switch (result) {
      Success(:final data) => data,
      FailureResult(:final failure) => throw failure,
    };
  },
);
