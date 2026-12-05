import '../../auth/domain/entities/user.dart';

/// Daftar permission (resource.action) — cerminan dari
/// `backend/src/constants/permissions.js`.
///
/// Dipakai untuk menyembunyikan menu dan tombol yang tidak boleh diakses.
/// Otorisasi yang sebenarnya tetap dilakukan server pada setiap request, jadi
/// matriks di sini hanya untuk tampilan. Bila matriks server berubah, perbarui
/// juga [RolePermissions].
class Permission {
  Permission._();

  // Akun & pengguna
  static const String usersRead = 'users.read';
  static const String usersApprove = 'users.approve';
  static const String usersUpdate = 'users.update';
  static const String usersDelete = 'users.delete';
  static const String usersImport = 'users.import';
  static const String usersExport = 'users.export';

  // Kelas, mata pelajaran, jadwal
  static const String classesRead = 'classes.read';
  static const String classesManage = 'classes.manage';
  static const String subjectsRead = 'subjects.read';
  static const String subjectsManage = 'subjects.manage';
  static const String schedulesRead = 'schedules.read';
  static const String schedulesManage = 'schedules.manage';

  // Absensi
  static const String attendanceReadOwn = 'attendance.read.own';
  static const String attendanceReadClass = 'attendance.read.class';
  static const String attendanceReadAll = 'attendance.read.all';
  static const String attendanceManage = 'attendance.manage';
  // Absen masuk/pulang lewat kamera (wajah + liveness + geofence).
  static const String attendanceCheckin = 'attendance.checkin';

  // Izin / sakit
  static const String leaveRequest = 'leave.request';
  static const String leaveApprove = 'leave.approve';

  // Laporan
  static const String reportsClass = 'reports.class';
  static const String reportsAll = 'reports.all';
  static const String reportsExport = 'reports.export';

  // Lain-lain
  static const String auditRead = 'audit.read';
  static const String settingsRead = 'settings.read';
  static const String settingsManage = 'settings.manage';
  static const String announcementsManage = 'announcements.manage';
  static const String chatModerate = 'chat.moderate';

  static const Set<String> all = <String>{
    usersRead,
    usersApprove,
    usersUpdate,
    usersDelete,
    usersImport,
    usersExport,
    classesRead,
    classesManage,
    subjectsRead,
    subjectsManage,
    schedulesRead,
    schedulesManage,
    attendanceReadOwn,
    attendanceReadClass,
    attendanceReadAll,
    attendanceManage,
    attendanceCheckin,
    leaveRequest,
    leaveApprove,
    reportsClass,
    reportsAll,
    reportsExport,
    auditRead,
    settingsRead,
    settingsManage,
    announcementsManage,
    chatModerate,
  };
}

/// Matriks role → permission (nilai bawaan server).
class RolePermissions {
  RolePermissions._();

  static const Map<UserRole, Set<String>> _matrix = <UserRole, Set<String>>{
    UserRole.superAdmin: Permission.all,
    UserRole.kepalaSekolah: <String>{
      Permission.usersRead,
      Permission.usersApprove,
      Permission.usersExport,
      Permission.classesRead,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadAll,
      Permission.attendanceCheckin,
      Permission.leaveApprove,
      Permission.reportsAll,
      Permission.reportsExport,
      Permission.auditRead,
      Permission.settingsRead,
      Permission.announcementsManage,
      Permission.chatModerate,
    },
    UserRole.wakasekKurikulum: <String>{
      Permission.usersRead,
      Permission.classesRead,
      Permission.classesManage,
      Permission.subjectsRead,
      Permission.subjectsManage,
      Permission.schedulesRead,
      Permission.schedulesManage,
      Permission.attendanceReadAll,
      Permission.attendanceCheckin,
      Permission.reportsAll,
      Permission.reportsExport,
      Permission.settingsRead,
      Permission.announcementsManage,
    },
    UserRole.wakasekKesiswaan: <String>{
      Permission.usersRead,
      Permission.classesRead,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadAll,
      Permission.attendanceCheckin,
      Permission.leaveApprove,
      Permission.reportsAll,
      Permission.reportsExport,
      Permission.settingsRead,
      Permission.announcementsManage,
      Permission.chatModerate,
    },
    UserRole.waliKelas: <String>{
      Permission.usersRead,
      Permission.classesRead,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadClass,
      Permission.attendanceCheckin,
      Permission.leaveApprove,
      Permission.reportsClass,
      Permission.reportsExport,
      Permission.announcementsManage,
    },
    UserRole.guruMapel: <String>{
      Permission.classesRead,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadClass,
      Permission.attendanceManage,
      Permission.attendanceCheckin,
      Permission.reportsClass,
    },
    UserRole.guruBk: <String>{
      Permission.usersRead,
      Permission.classesRead,
      Permission.schedulesRead,
      Permission.attendanceReadAll,
      Permission.attendanceCheckin,
      Permission.leaveApprove,
      Permission.reportsClass,
      Permission.reportsExport,
      Permission.announcementsManage,
      Permission.chatModerate,
    },
    UserRole.stafTu: <String>{
      Permission.usersRead,
      Permission.usersApprove,
      Permission.usersUpdate,
      Permission.usersImport,
      Permission.usersExport,
      Permission.classesRead,
      Permission.classesManage,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadAll,
      Permission.attendanceManage,
      Permission.attendanceCheckin,
      Permission.reportsAll,
      Permission.reportsExport,
      Permission.settingsRead,
      Permission.settingsManage,
    },
    UserRole.ketuaKelas: <String>{
      Permission.classesRead,
      Permission.subjectsRead,
      Permission.schedulesRead,
      Permission.attendanceReadClass,
      Permission.attendanceCheckin,
    },
    // Siswa & orang tua hanya boleh melihat jadwal kelasnya/anaknya (dibatasi
    // oleh server), bukan data sekolah.
    UserRole.siswa: <String>{
      Permission.attendanceReadOwn,
      Permission.attendanceCheckin,
      Permission.leaveRequest,
      Permission.schedulesRead,
    },
    UserRole.orangTua: <String>{
      Permission.attendanceReadOwn,
      Permission.leaveRequest,
      Permission.schedulesRead,
    },
  };

  static Set<String> of(UserRole role) => _matrix[role] ?? const <String>{};

  static bool has(UserRole role, String permission) =>
      of(role).contains(permission);

  static bool hasAny(UserRole role, Iterable<String> permissions) =>
      permissions.any((permission) => has(role, permission));
}

/// Permission yang menandakan role punya akses ke halaman admin.
class AdminAccess {
  AdminAccess._();

  /// Akses admin tingkat kelas (cerminan `CLASS_LEVEL_ADMIN_PERMISSIONS`).
  static const Set<String> classLevel = <String>{
    Permission.usersRead,
    Permission.classesManage,
    Permission.subjectsManage,
    Permission.schedulesManage,
    Permission.attendanceReadClass,
    Permission.attendanceManage,
    Permission.reportsClass,
  };

  /// Akses admin tingkat sekolah (`SCHOOL_LEVEL_ADMIN_PERMISSIONS`).
  static const Set<String> schoolLevel = <String>{
    Permission.usersApprove,
    Permission.usersUpdate,
    Permission.usersImport,
    Permission.attendanceReadAll,
    Permission.reportsAll,
    Permission.auditRead,
    Permission.settingsManage,
  };

  /// Permission untuk menu yang benar-benar ada di panel admin saat ini.
  ///
  /// Role seperti ketua kelas memang termasuk admin tingkat kelas, tetapi
  /// belum punya halaman yang bisa dibuka (absensi kelas menyusul di Fase 3),
  /// jadi kartu panel admin disembunyikan supaya tidak berakhir di pesan
  /// "akses tidak tersedia".
  static const Set<String> panelMenus = <String>{
    Permission.usersRead,
    Permission.reportsAll,
    Permission.reportsClass,
    Permission.auditRead,
  };

  /// Apakah role boleh membuka panel admin?
  static bool canOpen(UserRole role) =>
      RolePermissions.hasAny(role, panelMenus);

  /// Apakah role boleh melihat dashboard ringkasan sekolah?
  static bool canSeeDashboard(UserRole role) =>
      RolePermissions.hasAny(role, schoolLevel);
}
