'use strict';

const { ROLES } = require('./roles');

/**
 * Daftar permission (resource.action). Role → permission dipetakan di
 * ROLE_PERMISSIONS dan disimpan di koleksi `roles` (bisa disesuaikan admin).
 */
const PERMISSIONS = Object.freeze({
  // Akun & pengguna
  USERS_READ: 'users.read',
  USERS_APPROVE: 'users.approve',
  USERS_UPDATE: 'users.update',
  USERS_DELETE: 'users.delete',
  USERS_IMPORT: 'users.import',
  USERS_EXPORT: 'users.export',

  // Kelas, mata pelajaran, jadwal
  CLASSES_READ: 'classes.read',
  CLASSES_MANAGE: 'classes.manage',
  SUBJECTS_READ: 'subjects.read',
  SUBJECTS_MANAGE: 'subjects.manage',
  SCHEDULES_READ: 'schedules.read',
  SCHEDULES_MANAGE: 'schedules.manage',

  // Absensi
  ATTENDANCE_READ_OWN: 'attendance.read.own',
  ATTENDANCE_READ_CLASS: 'attendance.read.class',
  ATTENDANCE_READ_ALL: 'attendance.read.all',
  ATTENDANCE_MANAGE: 'attendance.manage',
  // Absen masuk/pulang lewat kamera (wajah + liveness + geofence).
  ATTENDANCE_CHECKIN: 'attendance.checkin',

  // Izin / sakit
  LEAVE_REQUEST: 'leave.request',
  LEAVE_APPROVE: 'leave.approve',

  // Laporan
  REPORTS_CLASS: 'reports.class',
  REPORTS_ALL: 'reports.all',
  REPORTS_EXPORT: 'reports.export',

  // Lain-lain
  AUDIT_READ: 'audit.read',
  SETTINGS_READ: 'settings.read',
  SETTINGS_MANAGE: 'settings.manage',
  ANNOUNCEMENTS_MANAGE: 'announcements.manage',
  CHAT_MODERATE: 'chat.moderate',
});

const P = PERMISSIONS;
const ALL_PERMISSIONS = Object.freeze(Object.values(P));

/** Role yang boleh melihat data seluruh sekolah (tanpa pembatasan kelas). */
const SCHOOL_WIDE_ROLES = Object.freeze([
  'super_admin',
  'kepala_sekolah',
  'wakasek_kurikulum',
  'wakasek_kesiswaan',
  'guru_bk',
  'staf_tu',
]);

/** Matriks default role → permission. */
const ROLE_PERMISSIONS = Object.freeze({
  super_admin: ALL_PERMISSIONS,

  kepala_sekolah: [
    P.USERS_READ,
    P.USERS_APPROVE,
    P.USERS_EXPORT,
    P.CLASSES_READ,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_ALL,
    P.ATTENDANCE_CHECKIN,
    P.LEAVE_APPROVE,
    P.REPORTS_ALL,
    P.REPORTS_EXPORT,
    P.AUDIT_READ,
    P.SETTINGS_READ,
    P.ANNOUNCEMENTS_MANAGE,
    P.CHAT_MODERATE,
  ],

  wakasek_kurikulum: [
    P.USERS_READ,
    P.CLASSES_READ,
    P.CLASSES_MANAGE,
    P.SUBJECTS_READ,
    P.SUBJECTS_MANAGE,
    P.SCHEDULES_READ,
    P.SCHEDULES_MANAGE,
    P.ATTENDANCE_READ_ALL,
    P.ATTENDANCE_CHECKIN,
    P.REPORTS_ALL,
    P.REPORTS_EXPORT,
    P.SETTINGS_READ,
    P.ANNOUNCEMENTS_MANAGE,
  ],

  wakasek_kesiswaan: [
    P.USERS_READ,
    P.CLASSES_READ,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_ALL,
    P.ATTENDANCE_CHECKIN,
    P.LEAVE_APPROVE,
    P.REPORTS_ALL,
    P.REPORTS_EXPORT,
    P.SETTINGS_READ,
    P.ANNOUNCEMENTS_MANAGE,
    P.CHAT_MODERATE,
  ],

  wali_kelas: [
    P.USERS_READ,
    P.CLASSES_READ,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_CLASS,
    P.ATTENDANCE_CHECKIN,
    P.LEAVE_APPROVE,
    P.REPORTS_CLASS,
    P.REPORTS_EXPORT,
    P.ANNOUNCEMENTS_MANAGE,
  ],

  guru_mapel: [
    P.CLASSES_READ,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_CLASS,
    P.ATTENDANCE_MANAGE,
    P.ATTENDANCE_CHECKIN,
    P.REPORTS_CLASS,
  ],

  guru_bk: [
    P.USERS_READ,
    P.CLASSES_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_ALL,
    P.ATTENDANCE_CHECKIN,
    P.LEAVE_APPROVE,
    P.REPORTS_CLASS,
    P.REPORTS_EXPORT,
    P.ANNOUNCEMENTS_MANAGE,
    P.CHAT_MODERATE,
  ],

  staf_tu: [
    P.USERS_READ,
    P.USERS_APPROVE,
    P.USERS_UPDATE,
    P.USERS_IMPORT,
    P.USERS_EXPORT,
    P.CLASSES_READ,
    P.CLASSES_MANAGE,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_ALL,
    P.ATTENDANCE_MANAGE,
    P.ATTENDANCE_CHECKIN,
    P.REPORTS_ALL,
    P.REPORTS_EXPORT,
    P.SETTINGS_READ,
    P.SETTINGS_MANAGE,
  ],

  ketua_kelas: [
    P.CLASSES_READ,
    P.SUBJECTS_READ,
    P.SCHEDULES_READ,
    P.ATTENDANCE_READ_CLASS,
    P.ATTENDANCE_CHECKIN,
  ],

  // Siswa & orang tua hanya boleh melihat jadwal kelasnya/anaknya (dibatasi
  // oleh utils/scope.js), bukan data sekolah.
  siswa: [
    P.ATTENDANCE_READ_OWN,
    P.ATTENDANCE_CHECKIN,
    P.LEAVE_REQUEST,
    P.SCHEDULES_READ,
  ],

  orang_tua: [P.ATTENDANCE_READ_OWN, P.LEAVE_REQUEST, P.SCHEDULES_READ],
});

/** Label role untuk tampilan UI & dokumen. */
const ROLE_LABELS = Object.freeze({
  super_admin: 'Super Admin',
  kepala_sekolah: 'Kepala Sekolah',
  wakasek_kurikulum: 'Wakasek Kurikulum',
  wakasek_kesiswaan: 'Wakasek Kesiswaan',
  wali_kelas: 'Wali Kelas',
  guru_mapel: 'Guru Mapel',
  guru_bk: 'Guru BK',
  staf_tu: 'Staf TU',
  ketua_kelas: 'Ketua Kelas',
  siswa: 'Siswa',
  orang_tua: 'Orang Tua',
});

const ROLE_DESCRIPTIONS = Object.freeze({
  super_admin: 'Akses penuh ke seluruh fitur dan pengaturan sistem.',
  kepala_sekolah: 'Memantau seluruh data sekolah, menyetujui akun, dan melihat audit log.',
  wakasek_kurikulum: 'Mengelola kelas, mata pelajaran, dan jadwal pelajaran.',
  wakasek_kesiswaan: 'Memantau kesiswaan, absensi, dan menyetujui izin/sakit.',
  wali_kelas: 'Mengelola siswa kelasnya, menyetujui izin, dan melihat laporan kelas.',
  guru_mapel: 'Mengajar sesuai jadwal dan mengisi absensi per mata pelajaran.',
  guru_bk: 'Mendampingi siswa, memantau absensi, dan memoderasi chat.',
  staf_tu: 'Mengelola akun, kelas, impor/ekspor data, dan absensi manual.',
  ketua_kelas: 'Melihat jadwal dan rekap absensi kelasnya.',
  siswa: 'Melakukan absensi, mengajukan izin, dan melihat riwayat sendiri.',
  orang_tua: 'Memantau absensi anak dan mengajukan izin.',
});

/** Permission yang menandakan role punya akses ke halaman admin (tingkat kelas). */
const CLASS_LEVEL_ADMIN_PERMISSIONS = Object.freeze([
  P.USERS_READ,
  P.CLASSES_MANAGE,
  P.SUBJECTS_MANAGE,
  P.SCHEDULES_MANAGE,
  P.ATTENDANCE_READ_CLASS,
  P.ATTENDANCE_MANAGE,
  P.REPORTS_CLASS,
]);

/** Permission yang menandakan role punya akses admin tingkat sekolah. */
const SCHOOL_LEVEL_ADMIN_PERMISSIONS = Object.freeze([
  P.USERS_APPROVE,
  P.USERS_UPDATE,
  P.USERS_IMPORT,
  P.ATTENDANCE_READ_ALL,
  P.REPORTS_ALL,
  P.AUDIT_READ,
  P.SETTINGS_MANAGE,
]);

function permissionsFor(role) {
  return ROLE_PERMISSIONS[role] || [];
}

function hasPermission(role, permission) {
  const granted = permissionsFor(role);
  return granted.includes('*') || granted.includes(permission);
}

function hasAnyPermission(role, permissions) {
  return permissions.some((permission) => hasPermission(role, permission));
}

module.exports = {
  PERMISSIONS,
  ALL_PERMISSIONS,
  ROLE_PERMISSIONS,
  ROLE_LABELS,
  ROLE_DESCRIPTIONS,
  SCHOOL_WIDE_ROLES,
  CLASS_LEVEL_ADMIN_PERMISSIONS,
  SCHOOL_LEVEL_ADMIN_PERMISSIONS,
  permissionsFor,
  hasPermission,
  hasAnyPermission,
  ROLES,
};
