'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');

const AppError = require('../src/utils/AppError');
const Role = require('../src/modules/roles/role.model');
const User = require('../src/modules/users/user.model');
const roleService = require('../src/modules/roles/role.service');
const reportService = require('../src/modules/reports/report.service');
const { PERMISSIONS } = require('../src/constants/permissions');

const actor = { _id: 'u1', role: 'staf_tu', status: 'active' };
const range = { from: '2026-12-01', to: '2026-12-05' };

function isForbidden(error) {
  assert.ok(error instanceof AppError, `harus AppError, dapat ${error?.name}`);
  assert.equal(error.statusCode, 403);
  assert.equal(error.code, 'FORBIDDEN');
  return true;
}

// ------------------------------------------------------------------ Fail closed

test('report.service: akses ditolak saat roleService gagal (fail closed)', async (t) => {
  const original = roleService.getPermissions;
  roleService.getPermissions = async () => {
    throw new Error('role service tidak tersedia');
  };
  t.after(() => {
    roleService.getPermissions = original;
  });

  await assert.rejects(() => reportService.attendanceReport(actor, range), isForbidden);
  await assert.rejects(() => reportService.attendanceXlsx(actor, range), isForbidden);
  await assert.rejects(() => reportService.attendancePdf(actor, range), isForbidden);
});

test('report.service: memakai mode strict saat memuat permission role', async (t) => {
  const originalGetPermissions = roleService.getPermissions;
  const originalFind = User.find;
  const calls = [];
  roleService.getPermissions = async (role, options) => {
    calls.push({ role, options });
    return [PERMISSIONS.REPORTS_ALL];
  };
  // Role dengan reports.all boleh lanjut ke query DB. Query-nya dihentikan di
  // sini supaya test tidak menunggu timeout koneksi MongoDB.
  User.find = () => {
    throw new Error('db tidak tersedia');
  };
  t.after(() => {
    roleService.getPermissions = originalGetPermissions;
    User.find = originalFind;
  });

  await assert.rejects(
    () => reportService.attendanceReport(actor, range),
    /db tidak tersedia/,
  );
  assert.deepEqual(calls, [{ role: 'staf_tu', options: { strict: true } }]);
});

test('report.service: hasil permission yang tidak valid dianggap tidak punya akses', async (t) => {
  const original = roleService.getPermissions;
  roleService.getPermissions = async () => null;
  t.after(() => {
    roleService.getPermissions = original;
  });

  await assert.rejects(() => reportService.attendanceReport(actor, range), isForbidden);
});

// ------------------------------------------------------------------ role.service

test('role.service: strict mode melempar error DB dan tidak memakai cache', async (t) => {
  const original = Role.findOne;
  let calls = 0;
  Role.findOne = () => {
    calls += 1;
    throw new Error('db down');
  };
  t.after(() => {
    Role.findOne = original;
    roleService.invalidateCache();
  });
  roleService.invalidateCache();

  // Mode biasa: memakai matriks konstanta dan hasilnya di-cache.
  const fallback = await roleService.getPermissions('staf_tu');
  assert.ok(fallback.includes(PERMISSIONS.REPORTS_ALL));

  // Mode strict: tetap melempar walau cache berisi fallback.
  await assert.rejects(
    () => roleService.getPermissions('staf_tu', { strict: true }),
    /db down/,
  );
  assert.equal(calls, 2, 'strict mode harus membaca DB, bukan cache');
});

test('role.service: strict mode mengembalikan permission dari dokumen DB', async (t) => {
  const original = Role.findOne;
  Role.findOne = () => ({
    lean: async () => ({ name: 'staf_tu', permissions: [PERMISSIONS.REPORTS_CLASS] }),
  });
  t.after(() => {
    Role.findOne = original;
    roleService.invalidateCache();
  });
  roleService.invalidateCache();

  const permissions = await roleService.getPermissions('staf_tu', { strict: true });
  assert.deepEqual(permissions, [PERMISSIONS.REPORTS_CLASS]);
});
