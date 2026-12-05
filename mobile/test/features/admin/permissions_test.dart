import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/features/admin/domain/permissions.dart';
import 'package:smart_absen/features/auth/domain/entities/user.dart';

void main() {
  group('RolePermissions', () {
    test('setiap role punya daftar permission', () {
      for (final role in UserRole.values) {
        expect(RolePermissions.of(role), isNotEmpty, reason: role.name);
      }
    });

    test('super admin memiliki seluruh permission', () {
      for (final permission in Permission.all) {
        expect(
          RolePermissions.has(UserRole.superAdmin, permission),
          isTrue,
          reason: permission,
        );
      }
    });

    test('permission tiap role berasal dari daftar resmi', () {
      for (final role in UserRole.values) {
        expect(
          RolePermissions.of(role).difference(Permission.all),
          isEmpty,
          reason: role.name,
        );
      }
    });

    test('siswa & orang tua hanya boleh melihat data sendiri', () {
      // Siswa juga boleh absen lewat kamera; orang tua tidak.
      const ownData = <String>{
        Permission.attendanceReadOwn,
        Permission.leaveRequest,
        Permission.schedulesRead,
      };
      expect(
        RolePermissions.of(UserRole.siswa),
        <String>{...ownData, Permission.attendanceCheckin},
      );
      expect(RolePermissions.of(UserRole.orangTua), ownData);

      for (final role in [UserRole.siswa, UserRole.orangTua]) {
        expect(AdminAccess.canOpen(role), isFalse, reason: role.name);
      }
    });

    test('selain orang tua, semua role boleh absen lewat kamera', () {
      for (final role in UserRole.values) {
        expect(
          RolePermissions.has(role, Permission.attendanceCheckin),
          role != UserRole.orangTua,
          reason: role.name,
        );
      }
    });

    test('staf TU boleh menyetujui akun tetapi tidak boleh membaca audit log',
        () {
      expect(
        RolePermissions.has(UserRole.stafTu, Permission.usersApprove),
        isTrue,
      );
      expect(
        RolePermissions.has(UserRole.stafTu, Permission.auditRead),
        isFalse,
      );
      expect(
        RolePermissions.has(UserRole.stafTu, Permission.reportsAll),
        isTrue,
      );
    });

    test('guru mapel hanya melihat laporan kelas', () {
      expect(
        RolePermissions.has(UserRole.guruMapel, Permission.reportsClass),
        isTrue,
      );
      expect(
        RolePermissions.has(UserRole.guruMapel, Permission.reportsAll),
        isFalse,
      );
      expect(
        RolePermissions.has(UserRole.guruMapel, Permission.usersRead),
        isFalse,
      );
    });

    test('kepala sekolah boleh menyetujui akun dan membaca audit log', () {
      expect(
        RolePermissions.has(UserRole.kepalaSekolah, Permission.usersApprove),
        isTrue,
      );
      expect(
        RolePermissions.has(UserRole.kepalaSekolah, Permission.auditRead),
        isTrue,
      );
      expect(
        RolePermissions.has(UserRole.kepalaSekolah, Permission.usersDelete),
        isFalse,
      );
    });
  });

  group('AdminAccess', () {
    test('role dengan permission admin bisa membuka panel', () {
      for (final role in [
        UserRole.superAdmin,
        UserRole.kepalaSekolah,
        UserRole.wakasekKurikulum,
        UserRole.wakasekKesiswaan,
        UserRole.waliKelas,
        UserRole.guruMapel,
        UserRole.guruBk,
        UserRole.stafTu,
      ]) {
        expect(AdminAccess.canOpen(role), isTrue, reason: role.name);
      }
    });

    test('ketua kelas, siswa, dan orang tua tidak bisa membuka panel', () {
      for (final role in [
        UserRole.ketuaKelas,
        UserRole.siswa,
        UserRole.orangTua,
      ]) {
        expect(AdminAccess.canOpen(role), isFalse, reason: role.name);
      }
    });

    test('dashboard hanya untuk role tingkat sekolah', () {
      expect(AdminAccess.canSeeDashboard(UserRole.superAdmin), isTrue);
      expect(AdminAccess.canSeeDashboard(UserRole.kepalaSekolah), isTrue);
      expect(AdminAccess.canSeeDashboard(UserRole.stafTu), isTrue);
      expect(AdminAccess.canSeeDashboard(UserRole.waliKelas), isFalse);
      expect(AdminAccess.canSeeDashboard(UserRole.guruMapel), isFalse);
    });
  });
}
