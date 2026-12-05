'use strict';

/** Daftar role sesuai spesifikasi RBAC SmartAbsen. */
const ROLES = [
  'super_admin',
  'kepala_sekolah',
  'wakasek_kurikulum',
  'wakasek_kesiswaan',
  'wali_kelas',
  'guru_mapel',
  'guru_bk',
  'staf_tu',
  'ketua_kelas',
  'siswa',
  'orang_tua',
];

/** Role yang boleh dipilih sendiri saat onboarding (selebihnya ditetapkan admin). */
const SELF_REGISTER_ROLES = [
  'siswa',
  'orang_tua',
  'guru_mapel',
  'guru_bk',
  'wali_kelas',
  'staf_tu',
];

const TEACHER_ROLES = [
  'kepala_sekolah',
  'wakasek_kurikulum',
  'wakasek_kesiswaan',
  'wali_kelas',
  'guru_mapel',
  'guru_bk',
];

const ACCOUNT_STATUSES = ['pending', 'active', 'rejected', 'suspended'];

module.exports = { ROLES, SELF_REGISTER_ROLES, TEACHER_ROLES, ACCOUNT_STATUSES };
