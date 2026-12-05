'use strict';

/**
 * Test integrasi Fase 2 (butuh MongoDB): RBAC, halaman admin, edit profil,
 * impor/ekspor Excel, laporan, dan audit log.
 * Di lokal dilewati bila MONGODB_URI tidak diisi.
 *
 *   MONGODB_URI=mongodb://127.0.0.1:27017/smartabsen_test npm test
 */
require('./setup');
process.env.RATE_LIMIT_MAX = process.env.RATE_LIMIT_MAX || '10000';
process.env.AUTH_RATE_LIMIT_MAX = process.env.AUTH_RATE_LIMIT_MAX || '1000';

// `node --test` menjalankan setiap file di proses terpisah secara paralel.
// Pakai database sendiri supaya dropDatabase() tidak menghapus data milik
// file test integrasi lain (auth.integration.test.js).
if (process.env.MONGODB_URI) {
  const uri = new URL(process.env.MONGODB_URI);
  uri.pathname = '/smartabsen_test_admin';
  process.env.MONGODB_URI = uri.toString();
}

const test = require('node:test');
const assert = require('node:assert/strict');
const mongoose = require('mongoose');
const request = require('supertest');
const bcrypt = require('bcryptjs');
const ExcelJS = require('exceljs');

const { createApp } = require('../src/app');
const { connectDatabase, disconnectDatabase } = require('../src/config/database');
const { ROLES } = require('../src/constants/roles');
const User = require('../src/modules/users/user.model');
const Class = require('../src/modules/classes/class.model');
const Schedule = require('../src/modules/schedules/schedule.model');
const roleService = require('../src/modules/roles/role.service');
const { signAccessToken } = require('../src/utils/jwt');
const { buildWorkbook } = require('../src/utils/excel');

const hasDb = Boolean(process.env.MONGODB_URI);
const app = createApp();

const PASSWORD = 'rahasia123';
const API = '/api/v1';

async function resetDatabase() {
  await connectDatabase();
  await mongoose.connection.dropDatabase();
  await mongoose.connection.syncIndexes();
  await roleService.seedRoles();
}

async function createUser({
  name,
  email,
  role,
  status = 'active',
  password = PASSWORD,
  ...extra
}) {
  return User.create({
    name,
    email,
    role,
    status,
    passwordHash: await bcrypt.hash(password, 12),
    needsOnboarding: false,
    emailVerified: true,
    ...extra,
  });
}

const auth = (user) => `Bearer ${signAccessToken({ sub: user._id.toString(), role: user.role })}`;

/** Parser biner untuk supertest (default-nya memotong body non-JSON). */
function binaryParser(res, callback) {
  const chunks = [];
  res.on('data', (chunk) => chunks.push(Buffer.from(chunk)));
  res.on('end', () => callback(null, Buffer.concat(chunks)));
}

function getBinary(url, token) {
  return request(app).get(url).set('Authorization', token).buffer(true).parse(binaryParser);
}

async function readSheet(buffer, sheetName) {
  const workbook = new ExcelJS.Workbook();
  await workbook.xlsx.load(buffer);
  return workbook.getWorksheet(sheetName) ?? workbook.worksheets[0];
}

const today = () => new Date().toISOString().slice(0, 10);

// ====================================================================== RBAC

test(
  'RBAC: matriks role, endpoint /roles, dan gating endpoint admin',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const tu = await createUser({ name: 'TU', email: 'tu@sekolah.sch.id', role: 'staf_tu' });
    const guru = await createUser({
      name: 'Guru',
      email: 'guru@sekolah.sch.id',
      role: 'guru_mapel',
    });
    const siswa = await createUser({
      name: 'Siswa',
      email: 'siswa@sekolah.sch.id',
      role: 'siswa',
    });
    const pending = await createUser({
      name: 'Calon',
      email: 'calon@sekolah.sch.id',
      role: 'siswa',
      status: 'pending',
    });

    // Daftar role hanya untuk pengguna terautentikasi.
    const roles = await request(app).get(`${API}/roles`).set('Authorization', auth(admin));
    assert.equal(roles.status, 200, JSON.stringify(roles.body));
    assert.equal(roles.body.data.roles.length, ROLES.length);
    assert.ok(roles.body.data.roles.every((role) => Array.isArray(role.permissions)));

    const noToken = await request(app).get(`${API}/roles`);
    assert.equal(noToken.status, 401);

    // Guru mapel awalnya boleh melihat mata pelajaran.
    const before = await request(app).get(`${API}/subjects`).set('Authorization', auth(guru));
    assert.equal(before.status, 200);

    // Super admin mengubah permission guru mapel.
    const patch = await request(app)
      .patch(`${API}/roles/guru_mapel`)
      .set('Authorization', auth(admin))
      .send({ permissions: ['classes.read', 'schedules.read'], label: 'Guru Mapel' });
    assert.equal(patch.status, 200);
    assert.deepEqual(patch.body.data.role.permissions.sort(), ['classes.read', 'schedules.read']);

    // Cache permission harus ikut invalid → akses dicabut seketika.
    const after = await request(app).get(`${API}/subjects`).set('Authorization', auth(guru));
    assert.equal(after.status, 403);
    assert.equal(after.body.error.code, 'FORBIDDEN');

    // Role super admin terkunci, role lain tidak boleh diubah oleh non-super-admin.
    const locked = await request(app)
      .patch(`${API}/roles/super_admin`)
      .set('Authorization', auth(admin))
      .send({ permissions: ['users.read'] });
    assert.equal(locked.status, 400);
    assert.equal(locked.body.error.code, 'ROLE_LOCKED');

    const byTu = await request(app)
      .patch(`${API}/roles/guru_mapel`)
      .set('Authorization', auth(tu))
      .send({ permissions: ['users.read'] });
    assert.equal(byTu.status, 403);

    const invalid = await request(app)
      .patch(`${API}/roles/guru_mapel`)
      .set('Authorization', auth(admin))
      .send({ permissions: ['users.read', 'entah.apa'] });
    assert.equal(invalid.status, 400);
    assert.equal(invalid.body.error.code, 'INVALID_PERMISSION');

    const unknownRole = await request(app)
      .patch(`${API}/roles/entah`)
      .set('Authorization', auth(admin))
      .send({ permissions: [] });
    assert.equal(unknownRole.status, 404);
    assert.equal(unknownRole.body.error.code, 'ROLE_NOT_FOUND');

    // Gating endpoint admin.
    const pendingUsers = await request(app).get(`${API}/users`).set('Authorization', auth(pending));
    assert.equal(pendingUsers.status, 403);
    assert.equal(pendingUsers.body.error.code, 'ACCOUNT_NOT_ACTIVE');

    const siswaUsers = await request(app).get(`${API}/users`).set('Authorization', auth(siswa));
    assert.equal(siswaUsers.status, 403);
    assert.equal(siswaUsers.body.error.code, 'FORBIDDEN');

    const siswaAudit = await request(app)
      .get(`${API}/audit-logs`)
      .set('Authorization', auth(siswa));
    assert.equal(siswaAudit.status, 403);

    // Audit log: perubahan role tercatat, filter & validasi query bekerja.
    const logs = await request(app).get(`${API}/audit-logs`).set('Authorization', auth(admin));
    assert.equal(logs.status, 200);
    assert.ok(logs.body.data.items.some((item) => item.action === 'role.update'));
    assert.equal(logs.body.data.total, logs.body.data.items.length);

    const filtered = await request(app)
      .get(`${API}/audit-logs?action=role.update&limit=5`)
      .set('Authorization', auth(admin));
    assert.equal(filtered.status, 200);
    assert.ok(filtered.body.data.items.length >= 1);
    assert.ok(filtered.body.data.items.every((item) => item.action === 'role.update'));

    const badQuery = await request(app)
      .get(`${API}/audit-logs?page=abc`)
      .set('Authorization', auth(admin));
    assert.equal(badQuery.status, 400);
    assert.equal(badQuery.body.error.code, 'VALIDATION_ERROR');

    const actions = await request(app)
      .get(`${API}/audit-logs/actions`)
      .set('Authorization', auth(admin));
    assert.equal(actions.status, 200);
    assert.ok(actions.body.data.actions.includes('role.update'));

    // Statistik akun.
    const stats = await request(app).get(`${API}/users/stats`).set('Authorization', auth(admin));
    assert.equal(stats.status, 200);
    assert.equal(stats.body.data.total, 5);
    assert.equal(stats.body.data.byStatus.active, 4);
    assert.equal(stats.body.data.byStatus.pending, 1);
  },
);

// ====================================================================== Edit profil

test(
  'PUT /users/me: edit profil, validasi, dan ganti kata sandi',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const guru = await createUser({
      name: 'Guru Fisika',
      email: 'guru@sekolah.sch.id',
      role: 'guru_mapel',
    });

    const login1 = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: guru.email, password: PASSWORD });
    const login2 = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: guru.email, password: PASSWORD });
    assert.equal(login1.status, 200);
    assert.equal(login2.status, 200);

    const access = login1.body.data.tokens.accessToken;
    const otherRefresh = login2.body.data.tokens.refreshToken;

    // 1. Edit profil
    const update = await request(app)
      .put(`${API}/users/me`)
      .set('Authorization', `Bearer ${access}`)
      .send({
        name: 'Guru Fisika Baru',
        phone: '081298765432',
        bio: 'Mengajar fisika kelas XII',
        birthDate: '1990-05-17',
        address: 'Jl. Merdeka No. 1',
      });
    assert.equal(update.status, 200);
    assert.equal(update.body.data.user.name, 'Guru Fisika Baru');
    assert.equal(update.body.data.user.phone, '081298765432');
    assert.equal(update.body.data.user.bio, 'Mengajar fisika kelas XII');
    assert.equal(update.body.data.user.address, 'Jl. Merdeka No. 1');
    assert.ok(String(update.body.data.user.birthDate).startsWith('1990-05-17'));
    // Role & status tidak bisa diubah lewat endpoint profil.
    assert.equal(update.body.data.user.role, 'guru_mapel');
    assert.equal(update.body.data.user.status, 'active');

    // 2. Validasi
    const empty = await request(app)
      .put(`${API}/users/me`)
      .set('Authorization', `Bearer ${access}`)
      .send({});
    assert.equal(empty.status, 400);
    assert.equal(empty.body.error.code, 'VALIDATION_ERROR');

    const escalation = await request(app)
      .put(`${API}/users/me`)
      .set('Authorization', `Bearer ${access}`)
      .send({ role: 'super_admin', status: 'active' });
    assert.equal(escalation.status, 400);

    const invalid = await request(app)
      .put(`${API}/users/me`)
      .set('Authorization', `Bearer ${access}`)
      .send({ phone: '123', birthDate: '17-05-1990' });
    assert.equal(invalid.status, 400);
    assert.ok(invalid.body.error.details.some((detail) => detail.field === 'phone'));
    assert.ok(invalid.body.error.details.some((detail) => detail.field === 'birthDate'));

    const noToken = await request(app).put(`${API}/users/me`).send({ name: 'Tanpa Token' });
    assert.equal(noToken.status, 401);

    // 3. Ganti kata sandi
    const wrong = await request(app)
      .put(`${API}/users/me/password`)
      .set('Authorization', `Bearer ${access}`)
      .send({ currentPassword: 'salahsekali', newPassword: 'passwordBaru1' });
    assert.equal(wrong.status, 400);
    assert.equal(wrong.body.error.code, 'INVALID_CURRENT_PASSWORD');

    const weak = await request(app)
      .put(`${API}/users/me/password`)
      .set('Authorization', `Bearer ${access}`)
      .send({ currentPassword: PASSWORD, newPassword: 'pendek' });
    assert.equal(weak.status, 400);

    const changed = await request(app)
      .put(`${API}/users/me/password`)
      .set('Authorization', `Bearer ${access}`)
      .send({ currentPassword: PASSWORD, newPassword: 'passwordBaru1' });
    assert.equal(changed.status, 200);
    assert.equal(changed.body.data.revokedSessions, 1);

    // Sesi lain dicabut; sesi saat ini tetap bisa dipakai.
    const revoked = await request(app)
      .post(`${API}/auth/refresh`)
      .send({ refreshToken: otherRefresh });
    assert.equal(revoked.status, 401);

    const stillMe = await request(app)
      .get(`${API}/auth/me`)
      .set('Authorization', `Bearer ${access}`);
    assert.equal(stillMe.status, 200);
    assert.equal(stillMe.body.data.user.name, 'Guru Fisika Baru');

    const oldPassword = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: guru.email, password: PASSWORD });
    assert.equal(oldPassword.status, 401);

    const newPassword = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: guru.email, password: 'passwordBaru1' });
    assert.equal(newPassword.status, 200);

    // 4. Audit log
    const logs = await request(app)
      .get(`${API}/audit-logs?actorId=${guru._id}`)
      .set('Authorization', auth(admin));
    assert.equal(logs.status, 200);
    const actions = logs.body.data.items.map((item) => item.action);
    assert.ok(actions.includes('profile.update'));
    assert.ok(actions.includes('profile.password_change'));
  },
);

// ====================================================================== Admin pengguna

test(
  'admin pengguna: filter, persetujuan, perubahan role, penangguhan, penghapusan',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const wali = await createUser({
      name: 'Wali Kelas',
      email: 'wali@sekolah.sch.id',
      role: 'wali_kelas',
    });
    const kelasA = await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });
    const kelasB = await Class.create({ name: 'X IPS 1', level: 'X', major: 'IPS' });
    wali.classId = kelasA._id;
    await wali.save();

    // Calon siswa mendaftar & mengisi onboarding.
    const register = await request(app).post(`${API}/auth/register`).send({
      name: 'Budi Santoso',
      email: 'budi@sekolah.sch.id',
      password: PASSWORD,
    });
    assert.equal(register.status, 201);
    const studentToken = register.body.data.tokens.accessToken;
    const studentId = register.body.data.user.id;

    const onboarding = await request(app)
      .post(`${API}/users/onboarding`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        requestedRole: 'siswa',
        nis: '2201001',
        classId: kelasA._id.toString(),
        phone: '081234567890',
      });
    assert.equal(onboarding.status, 200);

    const guruPending = await createUser({
      name: 'Guru Calon',
      email: 'guru@sekolah.sch.id',
      role: 'guru_mapel',
      status: 'pending',
      requestedRole: 'guru_mapel',
      nip: '198705122011012001',
    });
    await createUser({
      name: 'Siswa Lain',
      email: 'lain@sekolah.sch.id',
      role: 'siswa',
      nis: '2201002',
      classId: kelasB._id,
    });

    // 1. Daftar & filter
    const pendingList = await request(app)
      .get(`${API}/users?status=pending`)
      .set('Authorization', auth(admin));
    assert.equal(pendingList.status, 200);
    assert.equal(pendingList.body.data.total, 2);

    const pendingSiswa = await request(app)
      .get(`${API}/users?status=pending&role=siswa`)
      .set('Authorization', auth(admin));
    assert.equal(pendingSiswa.body.data.total, 1);
    assert.equal(pendingSiswa.body.data.items[0].email, 'budi@sekolah.sch.id');

    const search = await request(app)
      .get(`${API}/users?search=BUDI`)
      .set('Authorization', auth(admin));
    assert.equal(search.body.data.total, 1);

    const byClass = await request(app)
      .get(`${API}/users?classId=${kelasA._id}`)
      .set('Authorization', auth(admin));
    assert.equal(byClass.body.data.total, 2); // wali kelas + Budi

    const badPage = await request(app)
      .get(`${API}/users?page=0`)
      .set('Authorization', auth(admin));
    assert.equal(badPage.status, 400);

    const badRole = await request(app)
      .get(`${API}/users?role=entah`)
      .set('Authorization', auth(admin));
    assert.equal(badRole.status, 400);

    // 2. Cakupan: wali kelas hanya melihat kelasnya sendiri.
    const waliList = await request(app).get(`${API}/users`).set('Authorization', auth(wali));
    assert.equal(waliList.status, 200);
    assert.equal(waliList.body.data.total, 2);
    assert.ok(
      waliList.body.data.items.every(
        (item) => item.class?.id === kelasA._id.toString() || item.id === wali._id.toString(),
      ),
    );

    const outside = await request(app)
      .get(`${API}/users/${guruPending._id}`)
      .set('Authorization', auth(wali));
    assert.equal(outside.status, 404);

    // 3. Persetujuan
    const approve = await request(app)
      .patch(`${API}/users/${studentId}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'approve', role: 'siswa', classId: kelasA._id.toString() });
    assert.equal(approve.status, 200);
    assert.equal(approve.body.data.user.status, 'active');
    assert.equal(approve.body.data.user.role, 'siswa');

    // Setelah aktif, siswa boleh melihat absensinya sendiri.
    const ownAttendance = await request(app)
      .get(`${API}/attendances`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.equal(ownAttendance.status, 200);

    // 4. Penolakan wajib disertai alasan.
    const rejectNoReason = await request(app)
      .patch(`${API}/users/${guruPending._id}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'reject' });
    assert.equal(rejectNoReason.status, 400);

    const reject = await request(app)
      .patch(`${API}/users/${guruPending._id}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'reject', reason: 'NIP tidak ditemukan' });
    assert.equal(reject.status, 200);
    assert.equal(reject.body.data.user.status, 'rejected');
    assert.equal(reject.body.data.user.rejectionReason, 'NIP tidak ditemukan');

    // 5. Penangguhan mencabut akses seketika.
    const suspend = await request(app)
      .patch(`${API}/users/${studentId}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'suspend', reason: 'Pelanggaran aturan' });
    assert.equal(suspend.status, 200);
    assert.equal(suspend.body.data.user.status, 'suspended');

    const suspendedAccess = await request(app)
      .get(`${API}/attendances`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.equal(suspendedAccess.status, 403);
    assert.equal(suspendedAccess.body.error.code, 'ACCOUNT_SUSPENDED');

    const activate = await request(app)
      .patch(`${API}/users/${studentId}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'activate' });
    assert.equal(activate.status, 200);
    assert.equal(activate.body.data.user.status, 'active');

    // 6. Ubah data akun (role, jabatan, NIS).
    const update = await request(app)
      .patch(`${API}/users/${studentId}`)
      .set('Authorization', auth(admin))
      .send({ role: 'ketua_kelas', title: 'Ketua X IPA 1', nis: '2201009' });
    assert.equal(update.status, 200);
    assert.equal(update.body.data.user.role, 'ketua_kelas');
    assert.equal(update.body.data.user.title, 'Ketua X IPA 1');
    assert.equal(update.body.data.user.nis, '2201009');

    const duplicateNis = await request(app)
      .patch(`${API}/users/${studentId}`)
      .set('Authorization', auth(admin))
      .send({ nis: '2201002' });
    assert.equal(duplicateNis.status, 409);
    assert.equal(duplicateNis.body.error.code, 'NIS_TAKEN');

    // 7. Tidak bisa mengubah akun sendiri; wali kelas tidak boleh menyetujui.
    const self = await request(app)
      .patch(`${API}/users/${admin._id}/status`)
      .set('Authorization', auth(admin))
      .send({ action: 'suspend', reason: 'x' });
    assert.equal(self.status, 400);
    assert.equal(self.body.error.code, 'SELF_ACTION');

    const byWali = await request(app)
      .patch(`${API}/users/${studentId}/status`)
      .set('Authorization', auth(wali))
      .send({ action: 'suspend', reason: 'x' });
    assert.equal(byWali.status, 403);

    // 8. Hapus
    const remove = await request(app)
      .delete(`${API}/users/${studentId}`)
      .set('Authorization', auth(admin));
    assert.equal(remove.status, 200);

    const gone = await request(app)
      .get(`${API}/users/${studentId}`)
      .set('Authorization', auth(admin));
    assert.equal(gone.status, 404);

    // 9. Audit log
    const logs = await request(app)
      .get(`${API}/audit-logs?targetType=user&limit=100`)
      .set('Authorization', auth(admin));
    const actions = logs.body.data.items.map((item) => item.action);
    for (const action of [
      'user.approve',
      'user.reject',
      'user.suspend',
      'user.activate',
      'user.update',
      'user.delete',
    ]) {
      assert.ok(actions.includes(action), `audit ${action} tidak ditemukan`);
    }
  },
);

// ====================================================================== Kelas, mapel, jadwal

test(
  'master data: kelas, mata pelajaran, dan jadwal',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const guru = await createUser({
      name: 'Guru',
      email: 'guru@sekolah.sch.id',
      role: 'guru_mapel',
    });
    const kelasA = await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });
    const kelasB = await Class.create({ name: 'X IPS 1', level: 'X', major: 'IPS' });
    const siswaA = await createUser({
      name: 'Siswa A',
      email: 'a@sekolah.sch.id',
      role: 'siswa',
      nis: '2201001',
      classId: kelasA._id,
    });
    const siswaB = await createUser({
      name: 'Siswa B',
      email: 'b@sekolah.sch.id',
      role: 'siswa',
      nis: '2201002',
      classId: kelasB._id,
    });

    // 1. Kelas
    const created = await request(app)
      .post(`${API}/classes`)
      .set('Authorization', auth(admin))
      .send({
        name: 'X IPA 2',
        level: 'X',
        major: 'IPA',
        academicYear: '2026/2027',
        waliKelasId: guru._id.toString(),
      });
    assert.equal(created.status, 201);
    assert.equal(created.body.data.class.waliKelas.name, 'Guru');
    const newClassId = created.body.data.class.id;

    const duplicate = await request(app)
      .post(`${API}/classes`)
      .set('Authorization', auth(admin))
      .send({ name: 'X IPA 2' });
    assert.equal(duplicate.status, 409);
    assert.equal(duplicate.body.error.code, 'CLASS_TAKEN');

    const invalidWali = await request(app)
      .post(`${API}/classes`)
      .set('Authorization', auth(admin))
      .send({ name: 'X IPA 3', waliKelasId: siswaA._id.toString() });
    assert.equal(invalidWali.status, 400);
    assert.equal(invalidWali.body.error.code, 'INVALID_WALI_KELAS');

    const publicClasses = await request(app).get(`${API}/classes`);
    assert.equal(publicClasses.status, 200);
    assert.equal(publicClasses.body.data.classes.length, 3);

    const allClasses = await request(app)
      .get(`${API}/classes/all?includeInactive=true`)
      .set('Authorization', auth(admin));
    assert.equal(allClasses.status, 200);
    const kelasAInfo = allClasses.body.data.classes.find((item) => item.id === kelasA._id.toString());
    assert.equal(kelasAInfo.studentCount, 1);

    const patched = await request(app)
      .patch(`${API}/classes/${newClassId}`)
      .set('Authorization', auth(admin))
      .send({ capacity: 40 });
    assert.equal(patched.status, 200);
    assert.equal(patched.body.data.class.capacity, 40);

    const students = await request(app)
      .get(`${API}/classes/${kelasA._id}/students`)
      .set('Authorization', auth(admin));
    assert.equal(students.status, 200);
    assert.equal(students.body.data.students.length, 1);
    assert.equal(students.body.data.students[0].nis, '2201001');

    // 2. Mata pelajaran
    const subject = await request(app)
      .post(`${API}/subjects`)
      .set('Authorization', auth(admin))
      .send({ code: 'fis', name: 'Fisika', teacherIds: [guru._id.toString()] });
    assert.equal(subject.status, 201);
    assert.equal(subject.body.data.subject.code, 'FIS');
    assert.equal(subject.body.data.subject.teachers[0].name, 'Guru');
    const subjectId = subject.body.data.subject.id;

    const duplicateSubject = await request(app)
      .post(`${API}/subjects`)
      .set('Authorization', auth(admin))
      .send({ code: 'FIS', name: 'Fisika Lain' });
    assert.equal(duplicateSubject.status, 409);
    assert.equal(duplicateSubject.body.error.code, 'SUBJECT_TAKEN');

    const invalidTeacher = await request(app)
      .post(`${API}/subjects`)
      .set('Authorization', auth(admin))
      .send({ code: 'BIO', name: 'Biologi', teacherIds: [siswaA._id.toString()] });
    assert.equal(invalidTeacher.status, 400);
    assert.equal(invalidTeacher.body.error.code, 'INVALID_TEACHER');

    const subjects = await request(app)
      .get(`${API}/subjects?search=fis`)
      .set('Authorization', auth(admin));
    assert.equal(subjects.body.data.subjects.length, 1);

    const patchedSubject = await request(app)
      .patch(`${API}/subjects/${subjectId}`)
      .set('Authorization', auth(admin))
      .send({ name: 'Fisika Dasar' });
    assert.equal(patchedSubject.status, 200);
    assert.equal(patchedSubject.body.data.subject.name, 'Fisika Dasar');

    // 3. Jadwal
    const schedule = await request(app)
      .post(`${API}/schedules`)
      .set('Authorization', auth(admin))
      .send({
        classId: kelasA._id.toString(),
        subjectId,
        teacherId: guru._id.toString(),
        dayOfWeek: 1,
        startTime: '07:00',
        endTime: '08:30',
      });
    assert.equal(schedule.status, 201);
    assert.equal(schedule.body.data.schedule.class.name, 'X IPA 1');
    assert.equal(schedule.body.data.schedule.subject.name, 'Fisika Dasar');
    const scheduleId = schedule.body.data.schedule.id;

    const classClash = await request(app)
      .post(`${API}/schedules`)
      .set('Authorization', auth(admin))
      .send({
        classId: kelasA._id.toString(),
        subjectId,
        teacherId: guru._id.toString(),
        dayOfWeek: 1,
        startTime: '08:00',
        endTime: '09:00',
      });
    assert.equal(classClash.status, 409);
    assert.equal(classClash.body.error.code, 'SCHEDULE_CONFLICT');

    const teacherClash = await request(app)
      .post(`${API}/schedules`)
      .set('Authorization', auth(admin))
      .send({
        classId: kelasB._id.toString(),
        subjectId,
        teacherId: guru._id.toString(),
        dayOfWeek: 1,
        startTime: '07:30',
        endTime: '09:00',
      });
    assert.equal(teacherClash.status, 409);

    const badTime = await request(app)
      .post(`${API}/schedules`)
      .set('Authorization', auth(admin))
      .send({
        classId: kelasB._id.toString(),
        subjectId,
        teacherId: guru._id.toString(),
        dayOfWeek: 2,
        startTime: '09:00',
        endTime: '08:00',
      });
    assert.equal(badTime.status, 400);

    const asGuru = await request(app).get(`${API}/schedules`).set('Authorization', auth(guru));
    assert.equal(asGuru.status, 200, JSON.stringify(asGuru.body));
    assert.equal(asGuru.body.data.schedules.length, 1);

    const asSiswaA = await request(app).get(`${API}/schedules`).set('Authorization', auth(siswaA));
    assert.equal(asSiswaA.status, 200, JSON.stringify(asSiswaA.body));
    assert.equal(asSiswaA.body.data.schedules.length, 1);

    const asSiswaB = await request(app).get(`${API}/schedules`).set('Authorization', auth(siswaB));
    assert.equal(asSiswaB.status, 200, JSON.stringify(asSiswaB.body));
    assert.equal(asSiswaB.body.data.schedules.length, 0);

    const patchedSchedule = await request(app)
      .patch(`${API}/schedules/${scheduleId}`)
      .set('Authorization', auth(admin))
      .send({ room: 'Lab Fisika' });
    assert.equal(patchedSchedule.status, 200);
    assert.equal(patchedSchedule.body.data.schedule.room, 'Lab Fisika');

    // Menonaktifkan jadwal tidak boleh gagal karena bentrok dengan jadwal lain,
    // tetapi mengaktifkannya kembali wajib dicek.
    const ghost = await Schedule.create({
      classId: kelasB._id,
      subjectId,
      teacherId: guru._id,
      dayOfWeek: 1,
      startTime: '07:30',
      endTime: '08:30',
    });

    const deactivated = await request(app)
      .patch(`${API}/schedules/${scheduleId}`)
      .set('Authorization', auth(admin))
      .send({ isActive: false });
    assert.equal(deactivated.status, 200, JSON.stringify(deactivated.body));
    assert.equal(deactivated.body.data.schedule.isActive, false);

    // Jadwal yang dinonaktifkan tidak lagi muncul di daftar (yang tersisa
    // hanya jadwal "ghost" milik guru yang sama).
    const hidden = await request(app).get(`${API}/schedules`).set('Authorization', auth(guru));
    assert.equal(
      hidden.body.data.schedules.some((item) => item.id === scheduleId),
      false,
    );

    const reactivated = await request(app)
      .patch(`${API}/schedules/${scheduleId}`)
      .set('Authorization', auth(admin))
      .send({ isActive: true });
    assert.equal(reactivated.status, 409);
    assert.equal(reactivated.body.error.code, 'SCHEDULE_CONFLICT');

    await ghost.deleteOne();

    const reactivatedOk = await request(app)
      .patch(`${API}/schedules/${scheduleId}`)
      .set('Authorization', auth(admin))
      .send({ isActive: true });
    assert.equal(reactivatedOk.status, 200, JSON.stringify(reactivatedOk.body));
    assert.equal(reactivatedOk.body.data.schedule.isActive, true);

    const removedSchedule = await request(app)
      .delete(`${API}/schedules/${scheduleId}`)
      .set('Authorization', auth(admin));
    assert.equal(removedSchedule.status, 200);

    // 4. Penghapusan kelas yang masih memiliki siswa → dinonaktifkan.
    const removedClass = await request(app)
      .delete(`${API}/classes/${kelasA._id}`)
      .set('Authorization', auth(admin));
    assert.equal(removedClass.status, 200);
    assert.equal(removedClass.body.data.mode, 'deactivated');

    const afterDelete = await request(app).get(`${API}/classes`);
    assert.ok(
      !afterDelete.body.data.classes.some((item) => item.id === kelasA._id.toString()),
      'kelas nonaktif seharusnya tidak tampil di daftar publik',
    );

    // 5. Mata pelajaran dinonaktifkan (soft delete).
    const removedSubject = await request(app)
      .delete(`${API}/subjects/${subjectId}`)
      .set('Authorization', auth(admin));
    assert.equal(removedSubject.status, 200);

    const activeSubjects = await request(app)
      .get(`${API}/subjects`)
      .set('Authorization', auth(admin));
    assert.equal(activeSubjects.body.data.subjects.length, 0);
  },
);

// ====================================================================== Absensi & laporan

test(
  'absensi manual dan laporan (JSON, Excel, PDF, dashboard)',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Staf TU',
      email: 'tu@sekolah.sch.id',
      role: 'staf_tu',
    });
    const wali = await createUser({
      name: 'Wali Kelas',
      email: 'wali@sekolah.sch.id',
      role: 'wali_kelas',
    });
    const guru = await createUser({
      name: 'Guru',
      email: 'guru@sekolah.sch.id',
      role: 'guru_mapel',
    });
    const kelasA = await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });
    const kelasB = await Class.create({ name: 'X IPS 1', level: 'X', major: 'IPS' });
    wali.classId = kelasA._id;
    await wali.save();

    const s1 = await createUser({
      name: 'Siswa Satu',
      email: 's1@sekolah.sch.id',
      role: 'siswa',
      nis: '2201001',
      classId: kelasA._id,
    });
    const s2 = await createUser({
      name: 'Siswa Dua',
      email: 's2@sekolah.sch.id',
      role: 'siswa',
      nis: '2201002',
      classId: kelasA._id,
    });
    const s3 = await createUser({
      name: 'Siswa Tiga',
      email: 's3@sekolah.sch.id',
      role: 'siswa',
      nis: '2201003',
      classId: kelasB._id,
    });
    const date = today();

    // 1. Input manual
    const first = await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(admin))
      .send({ userId: s1._id.toString(), date, status: 'hadir' });
    assert.equal(first.status, 201);
    assert.equal(first.body.data.attendance.status, 'hadir');
    assert.equal(first.body.data.attendance.class.name, 'X IPA 1');

    const second = await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(admin))
      .send({ userId: s2._id.toString(), date, status: 'alpa' });
    assert.equal(second.status, 201);

    await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(admin))
      .send({ userId: s3._id.toString(), date, status: 'izin' })
      .expect(201);

    // Input ulang di tanggal yang sama memperbarui, bukan menggandakan.
    const upsert = await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(admin))
      .send({ userId: s1._id.toString(), date, status: 'terlambat', note: 'Macet' });
    assert.equal(upsert.status, 201);
    assert.equal(upsert.body.data.attendance.status, 'terlambat');
    assert.equal(upsert.body.data.attendance.id, first.body.data.attendance.id);

    const notStudent = await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(admin))
      .send({ userId: guru._id.toString(), date, status: 'hadir' });
    assert.equal(notStudent.status, 400);
    assert.equal(notStudent.body.error.code, 'NOT_A_STUDENT');

    const byGuru = await request(app)
      .post(`${API}/attendances/manual`)
      .set('Authorization', auth(guru))
      .send({ userId: s1._id.toString(), date, status: 'hadir' });
    assert.equal(byGuru.status, 403);

    // 2. Daftar absensi sesuai cakupan
    const asAdmin = await request(app).get(`${API}/attendances`).set('Authorization', auth(admin));
    assert.equal(asAdmin.body.data.total, 3);

    const asWali = await request(app).get(`${API}/attendances`).set('Authorization', auth(wali));
    assert.equal(asWali.body.data.total, 2);

    const asSiswa = await request(app).get(`${API}/attendances`).set('Authorization', auth(s1));
    assert.equal(asSiswa.body.data.total, 1);
    assert.equal(asSiswa.body.data.items[0].status, 'terlambat');

    const asGuruList = await request(app)
      .get(`${API}/attendances`)
      .set('Authorization', auth(guru));
    assert.equal(asGuruList.body.data.total, 0);

    const byStatus = await request(app)
      .get(`${API}/attendances?status=izin`)
      .set('Authorization', auth(admin));
    assert.equal(byStatus.body.data.total, 1);

    const patched = await request(app)
      .patch(`${API}/attendances/${second.body.data.attendance.id}`)
      .set('Authorization', auth(admin))
      .send({ status: 'sakit', note: 'Demam' });
    assert.equal(patched.status, 200);
    assert.equal(patched.body.data.attendance.status, 'sakit');

    // 3. Laporan
    const waliReport = await request(app)
      .get(`${API}/reports/attendance?from=${date}&to=${date}`)
      .set('Authorization', auth(wali));
    assert.equal(waliReport.status, 200);
    assert.equal(waliReport.body.data.studentCount, 2);
    assert.equal(waliReport.body.data.summary.terlambat, 1);
    assert.equal(waliReport.body.data.summary.sakit, 1);
    assert.equal(waliReport.body.data.summary.total, 2);
    assert.equal(waliReport.body.data.summary.persenHadir, 50);

    const adminReport = await request(app)
      .get(`${API}/reports/attendance?from=${date}&to=${date}`)
      .set('Authorization', auth(admin));
    assert.equal(adminReport.body.data.studentCount, 3);
    assert.equal(adminReport.body.data.summary.total, 3);

    const outsideClass = await request(app)
      .get(`${API}/reports/attendance?classId=${kelasB._id}`)
      .set('Authorization', auth(wali));
    assert.equal(outsideClass.status, 403);

    const bySiswa = await request(app)
      .get(`${API}/reports/attendance`)
      .set('Authorization', auth(s1));
    assert.equal(bySiswa.status, 403);

    const invalidRange = await request(app)
      .get(`${API}/reports/attendance?from=2026-12-10&to=2026-12-01`)
      .set('Authorization', auth(admin));
    assert.equal(invalidRange.status, 400);
    assert.equal(invalidRange.body.error.code, 'INVALID_RANGE');

    // 4. Ekspor Excel
    const xlsx = await getBinary(
      `${API}/reports/attendance/export?format=xlsx&from=${date}&to=${date}`,
      auth(wali),
    );
    assert.equal(xlsx.status, 200);
    assert.match(xlsx.headers['content-type'], /spreadsheetml/);
    const sheet = await readSheet(xlsx.body, 'Rekap Siswa');
    assert.equal(sheet.rowCount, 3); // header + 2 siswa
    assert.equal(sheet.getRow(1).getCell(2).value, 'Nama');

    // 5. Ekspor PDF
    const pdf = await getBinary(
      `${API}/reports/attendance/export?format=pdf&from=${date}&to=${date}`,
      auth(admin),
    );
    assert.equal(pdf.status, 200);
    assert.equal(pdf.headers['content-type'], 'application/pdf');
    assert.equal(pdf.body.subarray(0, 5).toString(), '%PDF-');

    const exportBySiswa = await request(app)
      .get(`${API}/reports/attendance/export`)
      .set('Authorization', auth(s1));
    assert.equal(exportBySiswa.status, 403);

    // 6. Dashboard admin
    const dashboard = await request(app)
      .get(`${API}/reports/dashboard`)
      .set('Authorization', auth(admin));
    assert.equal(dashboard.status, 200);
    assert.equal(dashboard.body.data.users.total, 6);
    assert.equal(dashboard.body.data.classes, 2);
    assert.equal(dashboard.body.data.attendanceToday.total, 3);
    assert.ok(Array.isArray(dashboard.body.data.recentAudit));

    const dashboardByWali = await request(app)
      .get(`${API}/reports/dashboard`)
      .set('Authorization', auth(wali));
    assert.equal(dashboardByWali.status, 403);
  },
);

// ====================================================================== Impor/ekspor Excel

test(
  'impor/ekspor Excel pengguna: template, unggah, validasi per baris, laporan error',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Staf TU',
      email: 'tu@sekolah.sch.id',
      role: 'staf_tu',
    });
    // Audit log hanya boleh dibaca role yang punya permission audit.read.
    const superAdmin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const siswa = await createUser({
      name: 'Siswa',
      email: 'siswa@sekolah.sch.id',
      role: 'siswa',
      nis: '2201009',
    });
    await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });

    // 1. Template
    const template = await getBinary(`${API}/users/import/template`, auth(admin));
    assert.equal(template.status, 200);
    assert.match(template.headers['content-type'], /spreadsheetml/);
    const templateSheet = await readSheet(template.body);
    const headers = [];
    templateSheet.getRow(1).eachCell((cell) => headers.push(cell.value));
    assert.deepEqual(headers, [
      'Nama',
      'Email',
      'Peran',
      'NIS',
      'NIP',
      'Kelas',
      'Status',
      'Password',
    ]);

    // 2. Unggah berkas
    const columns = [
      { header: 'Nama', key: 'name' },
      { header: 'Email', key: 'email' },
      { header: 'Peran', key: 'role' },
      { header: 'NIS', key: 'nis' },
      { header: 'NIP', key: 'nip' },
      { header: 'Kelas', key: 'className' },
      { header: 'Status', key: 'status' },
      { header: 'Password', key: 'password' },
    ];
    const buffer = await buildWorkbook({
      sheetName: 'Pengguna',
      columns,
      rows: [
        {
          name: 'Budi Santoso',
          email: 'budi@sekolah.sch.id',
          role: 'siswa',
          nis: '2201001',
          nip: '',
          className: 'X IPA 1',
          status: 'active',
          password: PASSWORD,
        },
        {
          name: 'Siti Aminah',
          email: 'siti@sekolah.sch.id',
          role: 'siswa',
          nis: '2201002',
          nip: '',
          className: 'X IPA 1',
          status: 'active',
          password: '',
        },
        { name: 'Email Salah', email: 'bukan-email', role: 'siswa' },
        { name: 'Kelas Salah', email: 'kelas@sekolah.sch.id', role: 'siswa', className: 'X ZZZ' },
      ],
    });

    const imported = await request(app)
      .post(`${API}/users/import`)
      .set('Authorization', auth(admin))
      .attach('file', buffer, 'pengguna.xlsx');
    assert.equal(imported.status, 200);
    assert.equal(imported.body.data.total, 4);
    assert.equal(imported.body.data.created, 2);
    assert.equal(imported.body.data.updated, 0);
    assert.equal(imported.body.data.failed, 2);
    assert.deepEqual(
      imported.body.data.errors.map((error) => error.row).sort((a, b) => a - b),
      [4, 5],
    );
    assert.match(imported.body.data.errors[0].message, /email/i);

    // Akun hasil impor bisa login dengan password dari berkas.
    const login = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: 'budi@sekolah.sch.id', password: PASSWORD });
    assert.equal(login.status, 200);
    assert.equal(login.body.data.user.class.name, 'X IPA 1');

    // Tanpa password → password acak (tidak bisa ditebak).
    const random = await request(app)
      .post(`${API}/auth/login`)
      .send({ email: 'siti@sekolah.sch.id', password: PASSWORD });
    assert.equal(random.status, 401);

    // 3. Impor ulang memperbarui akun yang sudah ada.
    const secondBuffer = await buildWorkbook({
      sheetName: 'Pengguna',
      columns,
      rows: [
        {
          name: 'Budi Santoso Update',
          email: 'budi@sekolah.sch.id',
          role: 'siswa',
          nis: '2201001',
          className: 'X IPA 1',
        },
      ],
    });
    const reimport = await request(app)
      .post(`${API}/users/import`)
      .set('Authorization', auth(admin))
      .attach('file', secondBuffer, 'pengguna2.xlsx');
    assert.equal(reimport.status, 200);
    assert.equal(reimport.body.data.updated, 1);
    assert.equal(reimport.body.data.created, 0);

    // 4. Ekspor
    const exported = await getBinary(`${API}/users/export?role=siswa`, auth(admin));
    assert.equal(exported.status, 200);
    assert.match(exported.headers['content-type'], /spreadsheetml/);
    const exportSheet = await readSheet(exported.body, 'Pengguna');
    assert.equal(exportSheet.rowCount, 4); // header + 3 siswa (Budi, Siti, Siswa)
    const names = [2, 3, 4].map((row) => exportSheet.getRow(row).getCell(1).value).sort();
    assert.deepEqual(names, ['Budi Santoso Update', 'Siswa', 'Siti Aminah']);

    // 5. Validasi unggahan
    const noFile = await request(app)
      .post(`${API}/users/import`)
      .set('Authorization', auth(admin))
      .field('catatan', 'tanpa file');
    assert.equal(noFile.status, 400);
    assert.equal(noFile.body.error.code, 'FILE_REQUIRED');

    const notExcel = await request(app)
      .post(`${API}/users/import`)
      .set('Authorization', auth(admin))
      .attach('file', Buffer.from('ini bukan file excel'), 'pengguna.xlsx');
    assert.equal(notExcel.status, 400);
    assert.equal(notExcel.body.error.code, 'INVALID_EXCEL');

    const bySiswa = await request(app)
      .post(`${API}/users/import`)
      .set('Authorization', auth(siswa))
      .attach('file', buffer, 'pengguna.xlsx');
    assert.equal(bySiswa.status, 403);

    const exportBySiswa = await request(app)
      .get(`${API}/users/export`)
      .set('Authorization', auth(siswa));
    assert.equal(exportBySiswa.status, 403);

    // 6. Audit log (staf TU tidak punya permission audit.read)
    const logsByTu = await request(app)
      .get(`${API}/audit-logs`)
      .set('Authorization', auth(admin));
    assert.equal(logsByTu.status, 403);

    const logs = await request(app)
      .get(`${API}/audit-logs?action=users.import`)
      .set('Authorization', auth(superAdmin));
    assert.equal(logs.status, 200, JSON.stringify(logs.body));
    assert.equal(logs.body.data.total, 2);
    assert.equal(logs.body.data.items[0].metadata.created, 0);
  },
);

// ====================================================================== Pengaturan

test(
  'pengaturan sekolah: baca nilai bawaan dan ubah oleh admin',
  { skip: !hasDb },
  async (t) => {
    await resetDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const admin = await createUser({
      name: 'Admin',
      email: 'admin@sekolah.sch.id',
      role: 'super_admin',
    });
    const siswa = await createUser({
      name: 'Siswa',
      email: 'siswa@sekolah.sch.id',
      role: 'siswa',
    });

    const initial = await request(app).get(`${API}/settings`).set('Authorization', auth(siswa));
    assert.equal(initial.status, 200);
    assert.equal(initial.body.data.settings.schoolName, 'SmartAbsen School');

    const update = await request(app)
      .put(`${API}/settings`)
      .set('Authorization', auth(admin))
      .send({
        schoolName: 'SMA Negeri 1',
        npsn: '20260001',
        geofence: { latitude: -7.31, longitude: 108.2, radiusMeters: 200 },
        attendance: {
          checkInStart: '06:15',
          checkInEnd: '08:00',
          lateAfter: '07:20',
          checkOutStart: '14:00',
          checkOutEnd: '16:00',
        },
      });
    assert.equal(update.status, 200);
    assert.equal(update.body.data.settings.schoolName, 'SMA Negeri 1');
    assert.equal(update.body.data.settings.geofence.radiusMeters, 200);
    assert.equal(update.body.data.settings.attendance.lateAfter, '07:20');

    const invalid = await request(app)
      .put(`${API}/settings`)
      .set('Authorization', auth(admin))
      .send({ geofence: { latitude: -200, longitude: 0, radiusMeters: 10 } });
    assert.equal(invalid.status, 400);

    const bySiswa = await request(app)
      .put(`${API}/settings`)
      .set('Authorization', auth(siswa))
      .send({ schoolName: 'Sekolah Lain' });
    assert.equal(bySiswa.status, 403);
  },
);
