'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');
const { z } = require('zod');

const { ROLES } = require('../src/constants/roles');
const {
  PERMISSIONS,
  ALL_PERMISSIONS,
  ROLE_PERMISSIONS,
  SCHOOL_WIDE_ROLES,
  permissionsFor,
  hasPermission,
  hasAnyPermission,
} = require('../src/constants/permissions');
const { requireRoles, requirePermissions, requireAnyPermission } = require('../src/middlewares/rbac');
const roleService = require('../src/modules/roles/role.service');
const { validate } = require('../src/middlewares/validate');
const { errorHandler } = require('../src/middlewares/errorHandler');
const { upload, MAX_UPLOAD_BYTES } = require('../src/middlewares/upload');
const { buildWorkbook, readFirstSheet, sheetToRows } = require('../src/utils/excel');
const { buildTablePdf } = require('../src/utils/pdf');

/** Mini app: menyuntikkan req.user lalu menjalankan middleware RBAC. */
function appWith(middleware, user) {
  const app = express();
  app.use((req, res, next) => {
    req.user = user;
    next();
  });
  app.get('/uji', middleware, (req, res) => res.json({ success: true, data: { ok: true } }));
  app.use(errorHandler);
  return app;
}

const activeUser = { _id: 'u1', role: 'staf_tu', status: 'active' };

// ------------------------------------------------------------------ Matriks

test('matriks permission: setiap role punya daftar permission yang valid', () => {
  assert.deepEqual(Object.keys(ROLE_PERMISSIONS).sort(), [...ROLES].sort());

  for (const role of ROLES) {
    const permissions = ROLE_PERMISSIONS[role];
    assert.ok(Array.isArray(permissions), `permission ${role} harus array`);
    for (const permission of permissions) {
      assert.ok(
        ALL_PERMISSIONS.includes(permission),
        `permission ${permission} pada ${role} tidak dikenal`,
      );
    }
  }

  // Super admin memiliki seluruh permission.
  assert.deepEqual([...ROLE_PERMISSIONS.super_admin].sort(), [...ALL_PERMISSIONS].sort());
});

test('hasPermission / hasAnyPermission / permissionsFor', () => {
  assert.equal(hasPermission('staf_tu', PERMISSIONS.USERS_APPROVE), true);
  assert.equal(hasPermission('siswa', PERMISSIONS.USERS_READ), false);
  assert.equal(hasPermission('role-tidak-ada', PERMISSIONS.USERS_READ), false);
  assert.deepEqual(permissionsFor('role-tidak-ada'), []);

  assert.equal(
    hasAnyPermission('wali_kelas', [PERMISSIONS.USERS_APPROVE, PERMISSIONS.REPORTS_CLASS]),
    true,
  );
  assert.equal(
    hasAnyPermission('siswa', [PERMISSIONS.USERS_APPROVE, PERMISSIONS.REPORTS_CLASS]),
    false,
  );

  // Role tingkat sekolah tidak dibatasi kelas.
  assert.ok(SCHOOL_WIDE_ROLES.includes('kepala_sekolah'));
  assert.ok(!SCHOOL_WIDE_ROLES.includes('wali_kelas'));
  assert.ok(!SCHOOL_WIDE_ROLES.includes('siswa'));
});

test('role siswa & orang tua hanya boleh melihat absensi sendiri', () => {
  for (const role of ['siswa', 'orang_tua']) {
    const permissions = permissionsFor(role);
    assert.ok(permissions.includes(PERMISSIONS.ATTENDANCE_READ_OWN));
    assert.ok(!permissions.includes(PERMISSIONS.ATTENDANCE_READ_CLASS));
    assert.ok(!permissions.includes(PERMISSIONS.ATTENDANCE_READ_ALL));
    assert.ok(!permissions.includes(PERMISSIONS.USERS_READ));
    assert.ok(!permissions.includes(PERMISSIONS.AUDIT_READ));
    // Jadwal tetap boleh dilihat (dibatasi ke kelasnya/anaknya oleh server).
    assert.ok(permissions.includes(PERMISSIONS.SCHEDULES_READ));
  }
});

// ------------------------------------------------------------------ Middleware RBAC

test('requireRoles: mengizinkan role yang cocok dan menolak selainnya', async () => {
  const allowed = await request(appWith(requireRoles('super_admin', 'staf_tu'), activeUser)).get('/uji');
  assert.equal(allowed.status, 200);

  const denied = await request(appWith(requireRoles('super_admin'), activeUser)).get('/uji');
  assert.equal(denied.status, 403);
  assert.equal(denied.body.error.code, 'FORBIDDEN');
});

test('requirePermissions: 401 tanpa user dan 403 bila akun belum aktif', async () => {
  const noUser = await request(appWith(requirePermissions(PERMISSIONS.USERS_READ), undefined)).get('/uji');
  assert.equal(noUser.status, 401);
  assert.equal(noUser.body.error.code, 'NO_TOKEN');

  const pending = await request(
    appWith(requirePermissions(PERMISSIONS.USERS_READ), { ...activeUser, status: 'pending' }),
  ).get('/uji');
  assert.equal(pending.status, 403);
  assert.equal(pending.body.error.code, 'ACCOUNT_NOT_ACTIVE');
});

test('requirePermissions (AND) dan requireAnyPermission (OR) mengikuti permission role', async (t) => {
  const original = roleService.getPermissions;
  roleService.getPermissions = async () => ['users.read', 'classes.read'];
  t.after(() => {
    roleService.getPermissions = original;
  });

  const andOk = await request(
    appWith(requirePermissions(PERMISSIONS.USERS_READ, PERMISSIONS.CLASSES_READ), activeUser),
  ).get('/uji');
  assert.equal(andOk.status, 200);

  const andFail = await request(
    appWith(requirePermissions(PERMISSIONS.USERS_READ, PERMISSIONS.AUDIT_READ), activeUser),
  ).get('/uji');
  assert.equal(andFail.status, 403);
  assert.equal(andFail.body.error.code, 'FORBIDDEN');

  const orOk = await request(
    appWith(requireAnyPermission(PERMISSIONS.AUDIT_READ, PERMISSIONS.CLASSES_READ), activeUser),
  ).get('/uji');
  assert.equal(orOk.status, 200);

  const orFail = await request(
    appWith(requireAnyPermission(PERMISSIONS.AUDIT_READ, PERMISSIONS.REPORTS_ALL), activeUser),
  ).get('/uji');
  assert.equal(orFail.status, 403);
});

// ------------------------------------------------------------------ Validasi query

test('validate(schema, "query") mengganti req.query tanpa TypeError (Express 4)', async () => {
  const schema = z.object({
    page: z.coerce.number().int().min(1).default(1),
    limit: z.coerce.number().int().max(100).default(25),
    search: z.string().trim().optional(),
  });

  const app = express();
  app.get('/uji', validate(schema, 'query'), (req, res) => res.json({ query: req.query }));
  app.use(errorHandler);

  const ok = await request(app).get('/uji?page=2&limit=10&search=%20budi%20&asing=1');
  assert.equal(ok.status, 200);
  // Hasil parse: angka ter-coerce, spasi ter-trim, key asing dibuang.
  assert.deepEqual(ok.body.query, { page: 2, limit: 10, search: 'budi' });

  const invalid = await request(app).get('/uji?page=abc');
  assert.equal(invalid.status, 400);
  assert.equal(invalid.body.error.code, 'VALIDATION_ERROR');
  assert.equal(invalid.body.error.details[0].field, 'page');
});

// ------------------------------------------------------------------ Excel & PDF

test('excel: buildWorkbook -> readFirstSheet -> sheetToRows (roundtrip)', async () => {
  const buffer = await buildWorkbook({
    sheetName: 'Pengguna',
    columns: [
      { header: 'Nama', key: 'name' },
      { header: 'Email', key: 'email' },
    ],
    rows: [
      { name: 'Budi Santoso', email: 'budi@sekolah.sch.id' },
      { name: 'Siti Aminah', email: 'siti@sekolah.sch.id' },
      { name: '', email: '' }, // baris kosong diabaikan
    ],
  });
  assert.ok(Buffer.isBuffer(buffer));

  const sheet = await readFirstSheet(buffer);
  const rows = sheetToRows(sheet);
  assert.equal(rows.length, 2);
  assert.deepEqual(rows[0], {
    rowNumber: 2,
    data: { nama: 'Budi Santoso', email: 'budi@sekolah.sch.id' },
  });
  assert.equal(rows[1].data.nama, 'Siti Aminah');
});

test('pdf: buildTablePdf menghasilkan dokumen PDF yang valid', async () => {
  const buffer = await buildTablePdf({
    title: 'Laporan Absensi',
    subtitle: 'Periode 2026-12-01 s/d 2026-12-05',
    summary: 'Hadir: 2 • Alpa: 1',
    columns: [
      { header: 'No', key: 'no', width: 5 },
      { header: 'Nama', key: 'name', width: 20 },
    ],
    rows: [
      { no: 1, name: 'Budi Santoso' },
      { no: 2, name: 'Siti Aminah' },
    ],
    footer: 'Dicetak dari SmartAbsen',
  });

  assert.ok(Buffer.isBuffer(buffer));
  assert.equal(buffer.subarray(0, 5).toString(), '%PDF-');
  assert.ok(buffer.length > 800);
});

// ------------------------------------------------------------------ Pemasangan route

test('seluruh endpoint Fase 2 terpasang dan menolak request tanpa token', async () => {
  const { createApp } = require('../src/app');
  const app = createApp();

  const protectedRoutes = [
    ['get', '/api/v1/users'],
    ['get', '/api/v1/users/stats'],
    ['get', '/api/v1/users/export'],
    ['get', '/api/v1/users/import/template'],
    ['post', '/api/v1/users/import'],
    ['get', '/api/v1/classes/all'],
    ['get', '/api/v1/subjects'],
    ['get', '/api/v1/schedules'],
    ['get', '/api/v1/attendances'],
    ['get', '/api/v1/reports/attendance'],
    ['get', '/api/v1/reports/attendance/export'],
    ['get', '/api/v1/reports/dashboard'],
    ['get', '/api/v1/roles'],
    ['get', '/api/v1/audit-logs'],
    ['get', '/api/v1/audit-logs/actions'],
    ['get', '/api/v1/settings'],
  ];

  for (const [method, path] of protectedRoutes) {
    const res = await request(app)[method](path);
    assert.equal(res.status, 401, `${method.toUpperCase()} ${path} seharusnya 401`);
    assert.equal(res.body.error.code, 'NO_TOKEN');
  }

  // Endpoint publik tetap terbuka.
  const health = await request(app).get('/api/v1/health');
  assert.equal(health.status, 200);
});

// ------------------------------------------------------------------ Upload

test('upload: file diterima di memori, file terlalu besar ditolak 400', async () => {
  const app = express();
  app.post('/unggah', upload.single('file'), (req, res) =>
    res.json({
      size: req.file?.buffer?.length ?? 0,
      name: req.file?.originalname ?? null,
    }),
  );
  app.use(errorHandler);

  const ok = await request(app)
    .post('/unggah')
    .attach('file', Buffer.from('halo'), 'data.xlsx');
  assert.equal(ok.status, 200);
  assert.equal(ok.body.size, 4);
  assert.equal(ok.body.name, 'data.xlsx');

  const tooBig = await request(app)
    .post('/unggah')
    .attach('file', Buffer.alloc(MAX_UPLOAD_BYTES + 1024), 'besar.xlsx');
  assert.equal(tooBig.status, 400);
  assert.equal(tooBig.body.error.code, 'UPLOAD_ERROR');
});
