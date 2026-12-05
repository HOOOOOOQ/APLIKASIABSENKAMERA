'use strict';

const bcrypt = require('bcryptjs');
const crypto = require('crypto');

const User = require('./user.model');
const Class = require('../classes/class.model');
const userService = require('./user.service');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const { buildWorkbook, readFirstSheet, sheetToRows } = require('../../utils/excel');
const { ROLES, ACCOUNT_STATUSES } = require('../../constants/roles');

const MAX_IMPORT_ROWS = 1000;
const MAX_EXPORT_ROWS = 5000;

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const DIGITS_REGEX = /^[0-9]{5,20}$/;

/** Header Excel (ID/EN) → field internal. */
const HEADER_ALIASES = Object.freeze({
  nama: 'name',
  name: 'name',
  email: 'email',
  surel: 'email',
  peran: 'role',
  role: 'role',
  nis: 'nis',
  nip: 'nip',
  kelas: 'className',
  class: 'className',
  status: 'status',
  password: 'password',
  sandi: 'password',
  'kata sandi': 'password',
});

const IMPORT_COLUMNS = [
  { header: 'Nama', key: 'name', width: 26 },
  { header: 'Email', key: 'email', width: 30 },
  { header: 'Peran', key: 'role', width: 18 },
  { header: 'NIS', key: 'nis', width: 14 },
  { header: 'NIP', key: 'nip', width: 20 },
  { header: 'Kelas', key: 'className', width: 14 },
  { header: 'Status', key: 'status', width: 14 },
  { header: 'Password', key: 'password', width: 18 },
];

const EXPORT_COLUMNS = [
  { header: 'Nama', key: 'name', width: 26 },
  { header: 'Email', key: 'email', width: 30 },
  { header: 'Peran', key: 'role', width: 18 },
  { header: 'Status', key: 'status', width: 14 },
  { header: 'NIS', key: 'nis', width: 14 },
  { header: 'NIP', key: 'nip', width: 20 },
  { header: 'Kelas', key: 'className', width: 14 },
  { header: 'Jabatan', key: 'title', width: 22 },
  { header: 'Terakhir Login', key: 'lastLoginAt', width: 20 },
  { header: 'Terdaftar', key: 'createdAt', width: 20 },
];

function formatDate(value) {
  return value ? new Date(value).toISOString().slice(0, 19).replace('T', ' ') : '';
}

function randomPassword() {
  return `Sa-${crypto.randomBytes(8).toString('base64url')}1`;
}

/** Ekspor daftar user (sesuai filter) menjadi buffer .xlsx. */
async function exportUsers(actor, query) {
  const filter = await userService.buildUserFilter(actor, query);
  const users = await User.find(filter)
    .populate('classId', 'name')
    .sort(query.sort || '-createdAt')
    .limit(MAX_EXPORT_ROWS);

  const rows = users.map((user) => ({
    name: user.name,
    email: user.email,
    role: user.role,
    status: user.status,
    nis: user.nis ?? '',
    nip: user.nip ?? '',
    className: user.classId?.name ?? '',
    title: user.title ?? '',
    lastLoginAt: formatDate(user.lastLoginAt),
    createdAt: formatDate(user.createdAt),
  }));

  return buildWorkbook({ sheetName: 'Pengguna', columns: EXPORT_COLUMNS, rows });
}

/** Template kosong untuk impor. */
async function buildTemplate() {
  return buildWorkbook({
    sheetName: 'Pengguna',
    columns: IMPORT_COLUMNS,
    rows: [
      {
        name: 'Budi Santoso',
        email: 'budi@sekolah.sch.id',
        role: 'siswa',
        nis: '2201001',
        nip: '',
        className: 'X IPA 1',
        status: 'active',
        password: '',
      },
    ],
  });
}

function mapRow(data) {
  const mapped = {};
  for (const [header, value] of Object.entries(data)) {
    const key = HEADER_ALIASES[header];
    if (key) mapped[key] = value;
  }
  return mapped;
}

/**
 * Impor user dari file Excel.
 * Baris yang gagal tidak menghentikan proses; detailnya dikembalikan di `errors`.
 */
async function importUsers(actor, buffer, req) {
  let sheet;
  try {
    sheet = await readFirstSheet(buffer);
  } catch (error) {
    throw AppError.badRequest('File Excel tidak valid atau rusak', 'INVALID_EXCEL');
  }

  const rows = sheetToRows(sheet);
  if (rows.length === 0) {
    throw AppError.badRequest('File tidak memiliki baris data', 'EMPTY_FILE');
  }
  if (rows.length > MAX_IMPORT_ROWS) {
    throw AppError.badRequest(
      `Maksimal ${MAX_IMPORT_ROWS} baris per unggahan`,
      'TOO_MANY_ROWS',
    );
  }

  const classes = await Class.find().lean();
  const classByName = new Map(classes.map((item) => [item.name.toLowerCase(), item]));

  const summary = { total: rows.length, created: 0, updated: 0, failed: 0, errors: [] };

  for (const { rowNumber, data } of rows) {
    try {
      const mapped = mapRow(data);
      const name = (mapped.name ?? '').trim();
      const email = (mapped.email ?? '').trim().toLowerCase();

      if (!name || !email) throw new Error('Nama dan email wajib diisi');
      if (!EMAIL_REGEX.test(email)) throw new Error('Format email tidak valid');

      const role = (mapped.role || 'siswa').toLowerCase();
      if (!ROLES.includes(role)) throw new Error(`Peran tidak dikenal: ${mapped.role}`);
      if (role === 'super_admin' && actor.role !== 'super_admin') {
        throw new Error('Tidak boleh membuat akun super admin');
      }

      const status = (mapped.status || 'active').toLowerCase();
      if (!ACCOUNT_STATUSES.includes(status)) {
        throw new Error(`Status tidak dikenal: ${mapped.status}`);
      }

      const nis = mapped.nis || null;
      const nip = mapped.nip || null;
      if (nis && !DIGITS_REGEX.test(nis)) throw new Error('NIS harus 5-20 digit angka');
      if (nip && !DIGITS_REGEX.test(nip)) throw new Error('NIP harus 5-20 digit angka');

      let classId = null;
      if (mapped.className) {
        const schoolClass = classByName.get(mapped.className.toLowerCase());
        if (!schoolClass) throw new Error(`Kelas tidak ditemukan: ${mapped.className}`);
        classId = schoolClass._id;
      }

      const existing = await User.findOne({ email });
      if (existing) {
        if (nis) {
          const clash = await User.findOne({ nis, _id: { $ne: existing._id } });
          if (clash) throw new Error('NIS sudah dipakai akun lain');
        }
        if (nip) {
          const clash = await User.findOne({ nip, _id: { $ne: existing._id } });
          if (clash) throw new Error('NIP sudah dipakai akun lain');
        }

        existing.name = name;
        existing.role = role;
        existing.status = status;
        existing.needsOnboarding = false;
        if (classId) existing.classId = classId;
        if (nis) existing.nis = nis;
        if (nip) existing.nip = nip;
        await existing.save();
        summary.updated += 1;
      } else {
        const rawPassword = mapped.password || '';
        const password = rawPassword.length >= 8 ? rawPassword : randomPassword();
        await User.create({
          name,
          email,
          passwordHash: await bcrypt.hash(password, 12),
          role,
          status,
          classId,
          nis,
          nip,
          needsOnboarding: false,
          emailVerified: true,
        });
        summary.created += 1;
      }
    } catch (error) {
      summary.failed += 1;
      summary.errors.push({ row: rowNumber, message: error.message });
    }
  }

  await audit.record({
    actor,
    req,
    action: 'users.import',
    targetType: 'user',
    metadata: {
      total: summary.total,
      created: summary.created,
      updated: summary.updated,
      failed: summary.failed,
    },
  });

  return summary;
}

module.exports = { exportUsers, buildTemplate, importUsers, MAX_IMPORT_ROWS };
