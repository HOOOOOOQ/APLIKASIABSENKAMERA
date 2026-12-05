import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/exceptions.dart';
import 'package:smart_absen/core/error/failures.dart';
import 'package:smart_absen/core/error/result.dart';
import 'package:smart_absen/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:smart_absen/features/admin/data/models/admin_models.dart';
import 'package:smart_absen/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:smart_absen/features/admin/domain/entities/paginated.dart';
import 'package:smart_absen/features/admin/domain/entities/user_status_action.dart';
import 'package:smart_absen/features/auth/data/models/user_model.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';

class FakeAdminRemote implements AdminRemoteDataSource {
  Object? error;
  int getUsersCalls = 0;
  String? lastStatus;
  String? lastSearch;
  String? lastAction;
  String? lastReason;
  String? lastRole;
  String? lastClassId;

  void _maybeThrow() {
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<Paginated<UserModel>> getUsers({
    int page = 1,
    int limit = 20,
    String? role,
    String? status,
    String? search,
  }) async {
    getUsersCalls++;
    lastStatus = status;
    lastSearch = search;
    _maybeThrow();
    return Paginated<UserModel>(
      items: const <UserModel>[
        UserModel(
          id: 'u1',
          name: 'Siti',
          email: 'siti@sekolah.sch.id',
          status: AccountStatus.pending,
        ),
      ],
      page: page,
      limit: limit,
      total: 1,
      totalPages: 1,
    );
  }

  @override
  Future<UserModel> getUser(String id) async {
    _maybeThrow();
    return UserModel(id: id, name: 'Siti', email: 'siti@sekolah.sch.id');
  }

  @override
  Future<UserModel> changeUserStatus(
    String id, {
    required String action,
    String? reason,
    String? role,
    String? classId,
    String? title,
  }) async {
    lastAction = action;
    lastReason = reason;
    lastRole = role;
    lastClassId = classId;
    _maybeThrow();
    return UserModel(
      id: id,
      name: 'Siti',
      email: 'siti@sekolah.sch.id',
      role: UserRole.fromString(role),
      status: AccountStatus.active,
    );
  }

  @override
  Future<Paginated<AuditLogModel>> getAuditLogs({
    int page = 1,
    int limit = 25,
    String? action,
    String? targetType,
    String? from,
    String? to,
  }) async {
    _maybeThrow();
    return Paginated<AuditLogModel>(
      items: const <AuditLogModel>[],
      page: page,
      limit: limit,
      total: 0,
      totalPages: 1,
    );
  }

  @override
  Future<List<String>> getAuditActions() async {
    _maybeThrow();
    return const <String>['user.approve'];
  }

  @override
  Future<AttendanceReportModel> getAttendanceReport({
    String? from,
    String? to,
    String? classId,
  }) async {
    _maybeThrow();
    return AttendanceReportModel.fromJson(<String, dynamic>{});
  }

  @override
  Future<DashboardModel> getDashboard() async {
    _maybeThrow();
    return DashboardModel.fromJson(<String, dynamic>{});
  }
}

void main() {
  late FakeAdminRemote remote;
  late AdminRepositoryImpl repository;

  setUp(() {
    remote = FakeAdminRemote();
    repository = AdminRepositoryImpl(remote);
  });

  test('getUsers meneruskan filter dan mengembalikan halaman', () async {
    final result = await repository.getUsers(status: 'pending', search: 'siti');

    expect(result, isA<Success<Paginated<User>>>());
    expect(result.dataOrNull?.items.single.name, 'Siti');
    expect(remote.lastStatus, 'pending');
    expect(remote.lastSearch, 'siti');
  });

  test('changeUserStatus menerjemahkan enum & role ke nilai string', () async {
    final result = await repository.changeUserStatus(
      'u1',
      action: UserStatusAction.approve,
      role: UserRole.guruMapel,
      classId: 'c1',
    );

    expect(result.dataOrNull?.status, AccountStatus.active);
    expect(result.dataOrNull?.role, UserRole.guruMapel);
    expect(remote.lastAction, 'approve');
    expect(remote.lastRole, 'guru_mapel');
    expect(remote.lastClassId, 'c1');
  });

  test('exception server menjadi ServerFailure', () async {
    remote.error = const ServerException(
      'Akses ditolak',
      code: 'FORBIDDEN',
      statusCode: 403,
    );

    final result = await repository.getUsers();

    expect(result.failureOrNull, isA<ServerFailure>());
    expect(result.failureOrNull?.code, 'FORBIDDEN');
  });

  test('exception jaringan menjadi NetworkFailure', () async {
    remote.error = const NetworkException();

    final result = await repository.getDashboard();

    expect(result.failureOrNull, isA<NetworkFailure>());
  });

  test('getAuditActions mengembalikan daftar action', () async {
    final result = await repository.getAuditActions();

    expect(result.dataOrNull, <String>['user.approve']);
  });
}
