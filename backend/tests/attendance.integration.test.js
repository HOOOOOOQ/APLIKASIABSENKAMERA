'use strict';

/**
 * Test integrasi Fase 3 (butuh MongoDB): absen masuk/pulang lewat kamera,
 * geofence, jam absen, perangkat, liveness, dan pendaftaran wajah.
 * Di lokal dilewati bila MONGODB_URI tidak diisi.
 *
 *   MONGODB_URI=mongodb://127.0.0.1:27017/smartabsen_test npm test
 */
require('./setup');
process.env.RATE_LIMIT_MAX = process.env.RATE_LIMIT_MAX || '10000';
process.env.AUTH_RATE_LIMIT_MAX = process.env.AUTH_RATE_LIMIT_MAX || '1000';
process.env.ATTENDANCE_RATE_LIMIT_MAX = process.env.ATTENDANCE_RATE_LIMIT_MAX || '1000';

// Database sendiri supaya dropDatabase() tidak menghapus data file test lain.
if (process.env.MONGODB_URI) {
  const uri = new URL(process.env.MONGODB_URI);
  uri.pathname = '/smartabsen_test_attendance';
  process.env.MONGODB_URI = uri.toString();
}

const test = require('node:test');
const assert = require('node:assert/strict');
const mongoose = require('mongoose');
const request = require('supertest');
const bcrypt = require('bcryptjs');

const { createApp } = require('../src/app');
const env = require('../src/config/env');
const { connectDatabase, disconnectDatabase } = require('../src/config/database');
const User = require('../src/modules/users/user.model');
const Class = require('../src/modules/classes/class.model');
const Setting = require('../src/modules/settings/setting.model');
const Attendance = require('../src/modules/attendances/attendance.model');
const AuditLog = require('../src/modules/audit/audit.model');
const FaceProfile = require('../src/modules/faces/face.model');
const Device = require('../src/modules/devices/device.model');
const faceService = require('../src/modules/faces/face.service');
const deviceService = require('../src/modules/devices/device.service');
const roleService = require('../src/modules/roles/role.service');
const { signAccessToken, signRefreshToken, hashToken } = require('../src/utils/jwt');
const { schoolNow, resolveCheckInStatus } = require('../src/utils/schoolTime');
const { faceCrop, blankJpeg } = require('./helpers/faceFixtures');

const hasDb = Boolean(process.env.MONGODB_URI);
const app = createApp();

const API = '/api/v1';
const PASSWORD = 'rahasia123';
const SCHOOL = { latitude: -6.2, longitude: 106.8, radiusMeters: 150 };
const INSIDE = { latitude: -6.2005, longitude: 106.8005, accuracy: 10 };
const OUTSIDE = { latitude: -6.21, longitude: 106.81, accuracy: 10 };
const OPEN_WINDOW = {
  checkInStart: '00:00',
  checkInEnd: '23:59',
  lateAfter: '23:59',
  checkOutStart: '00:00',
  checkOutEnd: '23:59',
};
const PHOTO = blankJpeg(96);
const LIVENESS = JSON.stringify({
  passed: true,
  challenges: [{ type: 'blink' }, { type: 'turn_left' }],
  durationMs: 2500,
});
const MATCH = { matched: true, distance: 0.21, threshold: 0.4 };
const MISMATCH = { matched: false, distance: 0.63, threshold: 0.4 };

const originalVerifyPhoto = faceService.verifyPhoto;

/** Mengganti verifikasi wajah (model asli dipakai pada test khusus). */
function stubFace(result) {
  faceService.verifyPhoto = async () => result;
}

function restoreFace() {
  faceService.verifyPhoto = originalVerifyPhoto;
}

async function resetDatabase() {
  await connectDatabase();
  await mongoose.connection.dropDatabase();
  await mongoose.connection.syncIndexes();
  await roleService.seedRoles();
  await Setting.create({ key: 'school', geofence: SCHOOL, attendance: OPEN_WINDOW });
}

async function setWindow(attendance) {
  await Setting.updateOne({ key: 'school' }, { $set: { attendance } });
}

async function setGeofence(geofence) {
  await Setting.updateOne({ key: 'school' }, { $set: { geofence } });
}

async function createUser({ name, email, role, status = 'active', ...extra }) {
  return User.create({
    name,
    email,
    role,
    status,
    passwordHash: await bcrypt.hash(PASSWORD, 12),
    needsOnboarding: false,
    emailVerified: true,
    ...extra,
  });
}

/** Membuat sesi login + access token seperti yang dilakukan endpoint login. */
async function loginAs(user, { deviceId = 'device-a' } = {}) {
  const sessionId = new mongoose.Types.ObjectId().toString();
  const refreshToken = signRefreshToken({ sub: user._id.toString(), sid: sessionId });
  const session = await deviceService.createSession({
    userId: user._id,
    sessionId,
    refreshTokenHash: hashToken(refreshToken),
    meta: { userAgent: 'SmartAbsen/1.0.0 (mobile)', ip: '127.0.0.1', deviceId },
  });
  const accessToken = signAccessToken({
    sub: user._id.toString(),
    role: user.role,
    status: user.status,
    sid: sessionId,
  });
  return { session, accessToken, refreshToken, deviceId };
}

async function enrollFakeFace(user) {
  await FaceProfile.create({
    userId: user._id,
    descriptors: [new Array(128).fill(0.01)],
    sampleCount: 3,
  });
  await User.updateOne({ _id: user._id }, { $set: { faceRegistered: true } });
}

function attendanceRequest(
  method, {
    token,
    deviceId,
    position,
    liveness,
    photo = PHOTO,
  },
) {
  let req = request(app).post(`${API}/attendances/${method}`);
  if (token) req = req.set('Authorization', `Bearer ${token}`);
  if (deviceId) req = req.set('X-Device-Id', deviceId);
  if (photo !== null) {
    req = req.attach('photo', photo, { filename: 'wajah.jpg', contentType: 'image/jpeg' });
  }
  if (position) {
    req = req.field('latitude', String(position.latitude));
    req = req.field('longitude', String(position.longitude));
    if (position.accuracy !== undefined) req = req.field('accuracy', String(position.accuracy));
  }
  if (liveness !== null) req = req.field('liveness', liveness);
  return req;
}

const checkIn = (options) => attendanceRequest('check-in', options);
const checkOut = (options) => attendanceRequest('check-out', options);

/** Siswa aktif dengan wajah terdaftar + sesi login di perangkat `device-a`. */
async function readyStudent(overrides = {}) {
  const student = await createUser({
    name: 'Budi Santoso',
    email: 'budi@sekolah.sch.id',
    role: 'siswa',
    nis: '2201001',
    ...overrides,
  });
  await enrollFakeFace(student);
  const auth = await loginAs(student);
  return { student, ...auth };
}

test('absen masuk: sukses, duplikat ditolak, audit tercatat', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { student, accessToken, deviceId } = await readyStudent();

  const before = await request(app)
    .get(`${API}/attendances/me/today`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(before.status, 200);
  assert.equal(before.body.data.attendance, null);
  assert.equal(before.body.data.canCheckIn, true);
  assert.equal(before.body.data.face.registered, true);
  assert.equal(before.body.data.geofence.configured, true);
  assert.equal(before.body.data.maxGpsAccuracyMeters, 100);

  const res = await checkIn({ token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS });
  assert.equal(res.status, 201);
  const attendance = res.body.data.attendance;
  const checkInTime = schoolNow(new Date(attendance.checkInAt));
  assert.equal(attendance.user.id, student._id.toString());
  assert.equal(attendance.date, checkInTime.date);
  assert.equal(attendance.method, 'face');
  assert.equal(attendance.status, resolveCheckInStatus(checkInTime.minutes, OPEN_WINDOW));
  assert.ok(attendance.distanceMeters > 0 && attendance.distanceMeters < 150);
  assert.equal(attendance.locationAccuracy, 10);

  const duplicate = await checkIn({
    token: accessToken,
    deviceId,
    position: INSIDE,
    liveness: LIVENESS,
  });
  assert.equal(duplicate.status, 409);
  assert.equal(duplicate.body.error.code, 'ALREADY_CHECKED_IN');
  assert.equal(duplicate.body.error.details.attendanceId, attendance.id);

  const after = await request(app)
    .get(`${API}/attendances/me/today`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(after.body.data.canCheckIn, false);
  assert.equal(after.body.data.canCheckOut, true);
  assert.equal(after.body.data.attendance.id, attendance.id);

  const logs = await AuditLog.find({ action: 'attendance.checkin' });
  assert.equal(logs.length, 1);
  assert.equal(logs[0].actorId.toString(), student._id.toString());
  assert.equal(logs[0].metadata.method, 'face');
  assert.deepEqual(logs[0].metadata.liveness, ['blink', 'turn_left']);

  const stored = await Attendance.findById(attendance.id);
  assert.equal(stored.faceDistance, 0.21);
  assert.equal(stored.deviceId, deviceId);
  assert.deepEqual(stored.livenessChallenges, ['blink', 'turn_left']);
});

test('absen masuk: status terlambat setelah lateAfter', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  await setWindow({ ...OPEN_WINDOW, lateAfter: '00:00' });
  const { accessToken, deviceId } = await readyStudent();

  const res = await checkIn({ token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS });
  assert.equal(res.status, 201);
  const checkInTime = schoolNow(new Date(res.body.data.attendance.checkInAt));
  const expected = checkInTime.minutes > 0 ? 'terlambat' : 'hadir';
  assert.equal(res.body.data.attendance.status, expected);
});

test('absen masuk: validasi foto, liveness, dan koordinat', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  const noPhoto = await checkIn({ ...base, photo: null });
  assert.equal(noPhoto.status, 400);
  assert.equal(noPhoto.body.error.code, 'PHOTO_REQUIRED');

  const noLiveness = await checkIn({ ...base, liveness: null });
  assert.equal(noLiveness.status, 400);
  assert.equal(noLiveness.body.error.code, 'LIVENESS_REQUIRED');

  const badJson = await checkIn({ ...base, liveness: '{bukan json' });
  assert.equal(badJson.status, 400);
  assert.equal(badJson.body.error.code, 'LIVENESS_REQUIRED');

  const notPassed = await checkIn({
    ...base,
    liveness: JSON.stringify({ passed: false, challenges: [{ type: 'blink' }] }),
  });
  assert.equal(notPassed.status, 400);
  assert.equal(notPassed.body.error.code, 'LIVENESS_FAILED');

  const singleChallenge = await checkIn({
    ...base,
    liveness: JSON.stringify({
      passed: true,
      challenges: [{ type: 'blink' }, { type: 'blink' }, { type: 'ngintip' }],
    }),
  });
  assert.equal(singleChallenge.status, 400);
  assert.equal(singleChallenge.body.error.code, 'LIVENESS_FAILED');

  const noCoordinate = await checkIn({ ...base, position: null });
  assert.equal(noCoordinate.status, 400);
  assert.equal(noCoordinate.body.error.code, 'INVALID_COORDINATE');

  const badCoordinate = await checkIn({ ...base, position: { latitude: 91, longitude: 0 } });
  assert.equal(badCoordinate.status, 400);
  assert.equal(badCoordinate.body.error.code, 'INVALID_COORDINATE');

  const badAccuracy = await checkIn({ ...base, position: { ...INSIDE, accuracy: -5 } });
  assert.equal(badAccuracy.status, 400);
  assert.equal(badAccuracy.body.error.code, 'INVALID_COORDINATE');

  // Validasi format foto memakai layanan asli (stub tidak membaca foto).
  restoreFace();
  const notJpeg = await checkIn({ ...base, photo: Buffer.from('bukan gambar') });
  assert.equal(notJpeg.status, 400);
  assert.equal(notJpeg.body.error.code, 'INVALID_IMAGE');
  stubFace(MATCH);

  const png = await request(app)
    .post(`${API}/attendances/check-in`)
    .set('Authorization', `Bearer ${accessToken}`)
    .set('X-Device-Id', deviceId)
    .attach('photo', PHOTO, { filename: 'wajah.png', contentType: 'image/png' })
    .field('latitude', String(INSIDE.latitude))
    .field('longitude', String(INSIDE.longitude))
    .field('liveness', LIVENESS);
  assert.equal(png.status, 400);
  assert.equal(png.body.error.code, 'INVALID_IMAGE');

  // Tidak ada satu pun request di atas yang membuat catatan absensi.
  assert.equal(await Attendance.countDocuments(), 0);
});

test('absen masuk: geofence dan akurasi GPS', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    env.ATTENDANCE_REQUIRE_GEOFENCE = 'true';
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  const outside = await checkIn({ ...base, position: OUTSIDE });
  assert.equal(outside.status, 403);
  assert.equal(outside.body.error.code, 'OUTSIDE_GEOFENCE');
  assert.ok(outside.body.error.details.distanceMeters > 150);
  assert.equal(outside.body.error.details.radiusMeters, 150);

  const lowAccuracy = await checkIn({ ...base, position: { ...INSIDE, accuracy: 500 } });
  assert.equal(lowAccuracy.status, 400);
  assert.equal(lowAccuracy.body.error.code, 'GPS_ACCURACY_LOW');

  // Geofence belum diatur: ditolak bila wajib, diizinkan bila dimatikan.
  await setGeofence({ latitude: 0, longitude: 0, radiusMeters: 150 });
  const notConfigured = await checkIn(base);
  assert.equal(notConfigured.status, 503);
  assert.equal(notConfigured.body.error.code, 'GEOFENCE_NOT_CONFIGURED');

  env.ATTENDANCE_REQUIRE_GEOFENCE = 'false';
  const skipped = await checkIn(base);
  assert.equal(skipped.status, 201);
  assert.equal(skipped.body.data.attendance.distanceMeters, null);
});

test('absen masuk: di luar jam absen', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  // Jendela absen 2 jam dari sekarang → pasti belum dibuka.
  const minutes = schoolNow().minutes;
  const start = `${String(Math.floor((minutes + 120) / 60) % 24).padStart(2, '0')}:${String(
    (minutes + 120) % 60,
  ).padStart(2, '0')}`;
  const end = `${String(Math.floor((minutes + 121) / 60) % 24).padStart(2, '0')}:${String(
    (minutes + 121) % 60,
  ).padStart(2, '0')}`;
  await setWindow({ ...OPEN_WINDOW, checkInStart: start, checkInEnd: end });

  const closed = await checkIn(base);
  assert.equal(closed.status, 400);
  assert.equal(closed.body.error.code, 'CHECK_IN_WINDOW_CLOSED');
  assert.equal(closed.body.error.details.checkInStart, start);

  const today = await request(app)
    .get(`${API}/attendances/me/today`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(today.body.data.canCheckIn, false);
  assert.notEqual(today.body.data.phase, 'check_in_open');
});

test('absen masuk: wajah belum terdaftar / tidak cocok', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  const { student, accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  stubFace(MISMATCH);
  const mismatch = await checkIn(base);
  assert.equal(mismatch.status, 403);
  assert.equal(mismatch.body.error.code, 'FACE_MISMATCH');

  await FaceProfile.deleteOne({ userId: student._id });
  stubFace(MATCH);
  const notRegistered = await checkIn(base);
  assert.equal(notRegistered.status, 400);
  assert.equal(notRegistered.body.error.code, 'FACE_NOT_REGISTERED');
  assert.equal(await Attendance.countDocuments(), 0);
});

test('absen masuk: perangkat dan sesi', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { student, accessToken, deviceId, session } = await readyStudent();
  const base = { token: accessToken, position: INSIDE, liveness: LIVENESS };

  const noDevice = await checkIn({ ...base, deviceId: null });
  assert.equal(noDevice.status, 400);
  assert.equal(noDevice.body.error.code, 'DEVICE_ID_REQUIRED');

  const otherDevice = await checkIn({ ...base, deviceId: 'device-lain' });
  assert.equal(otherDevice.status, 403);
  assert.equal(otherDevice.body.error.code, 'DEVICE_MISMATCH');

  // Sesi dicabut → access token masih sah, tetapi absen ditolak.
  await deviceService.revokeSession(session._id, student._id);
  const revoked = await checkIn({ ...base, deviceId });
  assert.equal(revoked.status, 401);
  assert.equal(revoked.body.error.code, 'SESSION_REVOKED');
  assert.equal(await Attendance.countDocuments(), 0);
});

test('absen masuk: sesi tanpa device ID diikat saat absen pertama', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const student = await createUser({
    name: 'Siti Aminah',
    email: 'siti@sekolah.sch.id',
    role: 'siswa',
  });
  await enrollFakeFace(student);
  const { session, accessToken } = await loginAs(student, { deviceId: null });

  const res = await checkIn({
    token: accessToken,
    deviceId: 'hp-baru',
    position: INSIDE,
    liveness: LIVENESS,
  });
  assert.equal(res.status, 201);

  const updated = await deviceService.findActiveSession(session._id, student._id);
  assert.equal(updated.deviceId, 'hp-baru');
});

test('absen masuk: permission dan status akun', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const parent = await createUser({
    name: 'Pak Wali',
    email: 'wali@sekolah.sch.id',
    role: 'orang_tua',
    childNis: '2201001',
  });
  const pending = await createUser({
    name: 'Calon Siswa',
    email: 'calon@sekolah.sch.id',
    role: 'siswa',
    status: 'pending',
  });
  const parentAuth = await loginAs(parent);
  const pendingAuth = await loginAs(pending);
  const base = { position: INSIDE, liveness: LIVENESS };

  const noToken = await checkIn(base);
  assert.equal(noToken.status, 401);
  assert.equal(noToken.body.error.code, 'NO_TOKEN');

  const forbidden = await checkIn({ ...base, token: parentAuth.accessToken, deviceId: 'device-a' });
  assert.equal(forbidden.status, 403);
  assert.equal(forbidden.body.error.code, 'FORBIDDEN');

  const notActive = await checkIn({
    ...base,
    token: pendingAuth.accessToken,
    deviceId: 'device-a',
  });
  assert.equal(notActive.status, 403);
  assert.equal(notActive.body.error.code, 'ACCOUNT_NOT_ACTIVE');
});

test('absen pulang: alur lengkap dan penolakan', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  const beforeCheckIn = await checkOut(base);
  assert.equal(beforeCheckIn.status, 400);
  assert.equal(beforeCheckIn.body.error.code, 'NOT_CHECKED_IN');

  const checkInRes = await checkIn(base);
  assert.equal(checkInRes.status, 201);
  assert.equal(checkInRes.body.data.attendance.checkOutAt, null);

  const out = await checkOut(base);
  assert.equal(out.status, 200);
  assert.ok(out.body.data.attendance.checkOutAt);
  assert.equal(out.body.data.attendance.id, checkInRes.body.data.attendance.id);

  const again = await checkOut(base);
  assert.equal(again.status, 409);
  assert.equal(again.body.error.code, 'ALREADY_CHECKED_OUT');

  const logs = await AuditLog.find({ action: 'attendance.checkout' });
  assert.equal(logs.length, 1);

  // Catatan izin/sakit tidak bisa di-check-out lewat kamera.
  const sick = await createUser({ name: 'Sakit', email: 'sakit@sekolah.sch.id', role: 'siswa' });
  await enrollFakeFace(sick);
  const sickAuth = await loginAs(sick);
  await Attendance.create({
    userId: sick._id,
    date: schoolNow().date,
    status: 'sakit',
    method: 'manual',
  });
  const notAllowed = await checkOut({
    token: sickAuth.accessToken,
    deviceId: sickAuth.deviceId,
    position: INSIDE,
    liveness: LIVENESS,
  });
  assert.equal(notAllowed.status, 403);
  assert.equal(notAllowed.body.error.code, 'CHECK_OUT_NOT_ALLOWED');
});

test('absen pulang: di luar jam absen', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MATCH);

  const { student, accessToken, deviceId } = await readyStudent();
  await Attendance.create({
    userId: student._id,
    date: schoolNow().date,
    status: 'hadir',
    method: 'face',
    checkInAt: new Date(),
  });

  const minutes = schoolNow().minutes;
  const start = `${String(Math.floor((minutes + 120) / 60) % 24).padStart(2, '0')}:${String(
    (minutes + 120) % 60,
  ).padStart(2, '0')}`;
  const end = `${String(Math.floor((minutes + 121) / 60) % 24).padStart(2, '0')}:${String(
    (minutes + 121) % 60,
  ).padStart(2, '0')}`;
  await setWindow({ ...OPEN_WINDOW, checkOutStart: start, checkOutEnd: end });

  const closed = await checkOut({
    token: accessToken,
    deviceId,
    position: INSIDE,
    liveness: LIVENESS,
  });
  assert.equal(closed.status, 400);
  assert.equal(closed.body.error.code, 'CHECK_OUT_WINDOW_CLOSED');
});

test('riwayat absensi milik sendiri', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  const schoolClass = await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });
  const { student, accessToken } = await readyStudent({ classId: schoolClass._id });
  const other = await createUser({ name: 'Lain', email: 'lain@sekolah.sch.id', role: 'siswa' });

  await Attendance.create([
    { userId: student._id, classId: schoolClass._id, date: '2026-12-01', status: 'hadir' },
    { userId: student._id, classId: schoolClass._id, date: '2026-12-03', status: 'izin' },
    { userId: other._id, date: '2026-12-03', status: 'hadir' },
  ]);

  const res = await request(app)
    .get(`${API}/attendances/me/history?limit=10`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(res.status, 200);
  assert.deepEqual(
    res.body.data.items.map((item) => item.date),
    ['2026-12-03', '2026-12-01'],
  );
  assert.equal(res.body.data.items[0].class.name, 'X IPA 1');

  const filtered = await request(app)
    .get(`${API}/attendances/me/history?from=2026-12-02&to=2026-12-03`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(filtered.body.data.items.length, 1);

  const invalid = await request(app)
    .get(`${API}/attendances/me/history?from=kemarin`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(invalid.status, 400);
  assert.equal(invalid.body.error.code, 'VALIDATION_ERROR');
});

test('pendaftaran wajah dengan model asli + absen end-to-end', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  const student = await createUser({
    name: 'Budi Santoso',
    email: 'budi@sekolah.sch.id',
    role: 'siswa',
  });
  const { accessToken, deviceId } = await loginAs(student);

  const statusBefore = await request(app)
    .get(`${API}/faces/status`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(statusBefore.status, 200);
  assert.equal(statusBefore.body.data.face.registered, false);

  const enroll = await request(app)
    .post(`${API}/faces/enroll`)
    .set('Authorization', `Bearer ${accessToken}`)
    .set('X-Device-Id', deviceId)
    .attach('photos', faceCrop('sample2Right', 1.6), { filename: '1.jpg', contentType: 'image/jpeg' })
    .attach('photos', faceCrop('sample2Right', 1.8), { filename: '2.jpg', contentType: 'image/jpeg' })
    .attach('photos', faceCrop('sample2Right', 2.0), { filename: '3.jpg', contentType: 'image/jpeg' });
  assert.equal(enroll.status, 201);
  assert.equal(enroll.body.data.face.registered, true);
  assert.equal(enroll.body.data.face.sampleCount, 3);

  const stored = await User.findById(student._id);
  assert.equal(stored.faceRegistered, true);
  const profile = await faceService.getProfile(student._id);
  assert.equal(profile.descriptors.length, 3);
  assert.equal(profile.descriptors[0].length, 128);

  // Absen dengan foto wajah yang sama (model asli) → diterima.
  const res = await checkIn({
    token: accessToken,
    deviceId,
    position: INSIDE,
    liveness: LIVENESS,
    photo: faceCrop('sample2Right', 1.9),
  });
  assert.equal(res.status, 201);

  // Akun kedua dengan wajah orang berbeda: hanya bisa absen dengan wajahnya
  // sendiri, bukan dengan wajah yang terdaftar pada akun pertama.
  const other = await createUser({ name: 'Lain', email: 'lain@sekolah.sch.id', role: 'siswa' });
  const otherAuth = await loginAs(other);
  const otherEnroll = await request(app)
    .post(`${API}/faces/enroll`)
    .set('Authorization', `Bearer ${otherAuth.accessToken}`)
    .set('X-Device-Id', otherAuth.deviceId)
    .attach('photos', faceCrop('sample3Left', 1.8), { filename: '1.jpg', contentType: 'image/jpeg' })
    .attach('photos', faceCrop('sample3Left', 1.9), { filename: '2.jpg', contentType: 'image/jpeg' })
    .attach('photos', faceCrop('sample3Left', 2.0), { filename: '3.jpg', contentType: 'image/jpeg' });
  assert.equal(otherEnroll.status, 201);

  const wrongFace = await checkIn({
    token: otherAuth.accessToken,
    deviceId: otherAuth.deviceId,
    position: INSIDE,
    liveness: LIVENESS,
    photo: faceCrop('sample2Right', 1.9),
  });
  assert.equal(wrongFace.status, 403);
  assert.equal(wrongFace.body.error.code, 'FACE_MISMATCH');

  const ownFace = await checkIn({
    token: otherAuth.accessToken,
    deviceId: otherAuth.deviceId,
    position: INSIDE,
    liveness: LIVENESS,
    photo: faceCrop('sample3Left', 2.1),
  });
  assert.equal(ownFace.status, 201);

  const logs = await AuditLog.find({ action: 'face.enroll' });
  assert.equal(logs.length, 2);
});

test('pendaftaran wajah: validasi jumlah, konsistensi, dan format', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  const student = await createUser({
    name: 'Budi Santoso',
    email: 'budi@sekolah.sch.id',
    role: 'siswa',
  });
  const { accessToken, deviceId } = await loginAs(student);
  const attach = (photos) => {
    let req = request(app)
      .post(`${API}/faces/enroll`)
      .set('Authorization', `Bearer ${accessToken}`)
      .set('X-Device-Id', deviceId);
    for (const [index, photo] of photos.entries()) {
      req = req.attach('photos', photo, {
        filename: `${index + 1}.jpg`,
        contentType: 'image/jpeg',
      });
    }
    return req;
  };

  const none = await attach([]);
  assert.equal(none.status, 400);
  assert.equal(none.body.error.code, 'TOO_FEW_SAMPLES');

  const tooFew = await attach([faceCrop('sample2Right', 1.8), faceCrop('sample2Right', 1.6)]);
  assert.equal(tooFew.status, 400);
  assert.equal(tooFew.body.error.code, 'TOO_FEW_SAMPLES');

  const inconsistent = await attach([
    faceCrop('sample2Right', 1.8),
    faceCrop('sample3Left', 1.8),
    faceCrop('sample2Right', 1.6),
  ]);
  assert.equal(inconsistent.status, 400);
  assert.equal(inconsistent.body.error.code, 'ENROLLMENT_INCONSISTENT');
  assert.ok(inconsistent.body.error.details.maxDistance > 0.4);

  const notJpeg = await attach([
    Buffer.from('bukan gambar'),
    faceCrop('sample2Right', 1.8),
    faceCrop('sample2Right', 1.6),
  ]);
  assert.equal(notJpeg.status, 400);
  assert.equal(notJpeg.body.error.code, 'INVALID_IMAGE');
  assert.equal(notJpeg.body.error.details.sample, 1);

  const blank = await attach([blankJpeg(128), faceCrop('sample2Right', 1.8), faceCrop('sample2Right', 1.6)]);
  assert.equal(blank.status, 400);
  assert.equal(blank.body.error.code, 'FACE_NOT_DETECTED');
  assert.equal(blank.body.error.details.sample, 1);

  // Tidak ada profil yang tersimpan dari percobaan yang gagal.
  assert.equal(await FaceProfile.countDocuments(), 0);
});

test('hapus wajah: sendiri dan oleh admin', { skip: !hasDb }, async (t) => {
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
  const { student, accessToken, deviceId } = await readyStudent();
  const adminAuth = await loginAs(admin);

  const self = await request(app)
    .delete(`${API}/faces/me`)
    .set('Authorization', `Bearer ${accessToken}`);
  assert.equal(self.status, 200);
  assert.equal(self.body.data.removed, true);
  assert.equal((await User.findById(student._id)).faceRegistered, false);

  await enrollFakeFace(student);
  const byAdmin = await request(app)
    .delete(`${API}/faces/${student._id}`)
    .set('Authorization', `Bearer ${adminAuth.accessToken}`);
  assert.equal(byAdmin.status, 200);
  assert.equal(byAdmin.body.data.removed, true);
  assert.equal(await FaceProfile.countDocuments(), 0);

  const again = await request(app)
    .delete(`${API}/faces/${student._id}`)
    .set('Authorization', `Bearer ${adminAuth.accessToken}`);
  assert.equal(again.status, 200);
  assert.equal(again.body.data.removed, false);

  const badId = await request(app)
    .delete(`${API}/faces/bukan-id`)
    .set('Authorization', `Bearer ${adminAuth.accessToken}`);
  assert.equal(badId.status, 400);
  assert.equal(badId.body.error.code, 'INVALID_ID');

  // Siswa biasa tidak boleh menghapus wajah orang lain.
  await enrollFakeFace(student);
  const forbidden = await request(app)
    .delete(`${API}/faces/${admin._id}`)
    .set('Authorization', `Bearer ${accessToken}`)
    .set('X-Device-Id', deviceId);
  assert.equal(forbidden.status, 403);
  assert.equal(forbidden.body.error.code, 'FORBIDDEN');
  assert.equal(await FaceProfile.countDocuments(), 1);
});

test('1 akun = 1 perangkat: login baru mencabut sesi lain', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  const student = await createUser({
    name: 'Budi Santoso',
    email: 'budi@sekolah.sch.id',
    role: 'siswa',
  });
  const admin = await createUser({
    name: 'Admin',
    email: 'admin@sekolah.sch.id',
    role: 'super_admin',
  });

  const login1 = await request(app)
    .post(`${API}/auth/login`)
    .set('X-Device-Id', 'hp-1')
    .send({ email: student.email, password: PASSWORD });
  const login2 = await request(app)
    .post(`${API}/auth/login`)
    .set('X-Device-Id', 'hp-2')
    .send({ email: student.email, password: PASSWORD });
  assert.equal(login1.status, 200);
  assert.equal(login2.status, 200);

  const refresh1 = await request(app)
    .post(`${API}/auth/refresh`)
    .send({ refreshToken: login1.body.data.tokens.refreshToken });
  assert.equal(refresh1.status, 401);
  assert.equal(refresh1.body.error.code, 'SESSION_REVOKED');

  const sessions = await request(app)
    .get(`${API}/auth/sessions`)
    .set('Authorization', `Bearer ${login2.body.data.tokens.accessToken}`);
  assert.equal(sessions.body.data.sessions.length, 1);

  const active = await Device.find({ userId: student._id, isActive: true });
  assert.equal(active.length, 1);
  assert.equal(active[0].deviceId, 'hp-2');

  // Super admin boleh login di dua perangkat sekaligus.
  const admin1 = await request(app)
    .post(`${API}/auth/login`)
    .set('X-Device-Id', 'web')
    .send({ email: admin.email, password: PASSWORD });
  const admin2 = await request(app)
    .post(`${API}/auth/login`)
    .set('X-Device-Id', 'hp-admin')
    .send({ email: admin.email, password: PASSWORD });
  const adminSessions = await request(app)
    .get(`${API}/auth/sessions`)
    .set('Authorization', `Bearer ${admin2.body.data.tokens.accessToken}`);
  assert.equal(adminSessions.body.data.sessions.length, 2);

  const adminRefresh = await request(app)
    .post(`${API}/auth/refresh`)
    .send({ refreshToken: admin1.body.data.tokens.refreshToken });
  assert.equal(adminRefresh.status, 200);
});

test('pengaturan sekolah: validasi jam absen dan geofence', { skip: !hasDb }, async (t) => {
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
  const student = await createUser({ name: 'Siswa', email: 'siswa@sekolah.sch.id', role: 'siswa' });
  const adminToken = (await loginAs(admin)).accessToken;
  const studentToken = (await loginAs(student)).accessToken;

  const read = await request(app)
    .get(`${API}/settings`)
    .set('Authorization', `Bearer ${studentToken}`);
  assert.equal(read.status, 200);
  assert.equal(read.body.data.settings.geofence.radiusMeters, 150);

  const forbidden = await request(app)
    .put(`${API}/settings`)
    .set('Authorization', `Bearer ${studentToken}`)
    .send({ schoolName: 'SMAN 1' });
  assert.equal(forbidden.status, 403);
  assert.equal(forbidden.body.error.code, 'FORBIDDEN');

  const put = (body) =>
    request(app).put(`${API}/settings`).set('Authorization', `Bearer ${adminToken}`).send(body);

  const reversed = await put({
    attendance: {
      checkInStart: '08:00',
      checkInEnd: '06:00',
      lateAfter: '07:00',
      checkOutStart: '14:00',
      checkOutEnd: '16:00',
    },
  });
  assert.equal(reversed.status, 400);
  assert.equal(reversed.body.error.code, 'VALIDATION_ERROR');

  const lateOutside = await put({
    attendance: {
      checkInStart: '06:00',
      checkInEnd: '08:00',
      lateAfter: '09:00',
      checkOutStart: '14:00',
      checkOutEnd: '16:00',
    },
  });
  assert.equal(lateOutside.status, 400);

  const smallRadius = await put({ geofence: { ...SCHOOL, radiusMeters: 5 } });
  assert.equal(smallRadius.status, 400);

  const badTime = await put({
    attendance: {
      checkInStart: '6 pagi',
      checkInEnd: '08:00',
      lateAfter: '07:00',
      checkOutStart: '14:00',
      checkOutEnd: '16:00',
    },
  });
  assert.equal(badTime.status, 400);

  const ok = await put({
    schoolName: 'SMAN 1 Tasikmalaya',
    geofence: { latitude: -7.3274, longitude: 108.2207, radiusMeters: 200 },
    attendance: {
      checkInStart: '06:30',
      checkInEnd: '08:30',
      lateAfter: '07:30',
      checkOutStart: '14:30',
      checkOutEnd: '16:30',
    },
  });
  assert.equal(ok.status, 200);
  assert.equal(ok.body.data.settings.schoolName, 'SMAN 1 Tasikmalaya');
  assert.equal(ok.body.data.settings.geofence.radiusMeters, 200);

  const today = await request(app)
    .get(`${API}/attendances/me/today`)
    .set('Authorization', `Bearer ${studentToken}`);
  assert.equal(today.body.data.window.checkInStart, '06:30');
  assert.equal(today.body.data.geofence.latitude, -7.3274);
  assert.equal(today.body.data.face.registered, false);
  assert.equal(today.body.data.canCheckIn, false);

  const logs = await AuditLog.find({ action: 'settings.update' });
  assert.equal(logs.length, 1);
});

test('rate limit absen dihitung per akun', { skip: !hasDb }, async (t) => {
  await resetDatabase();
  t.after(async () => {
    restoreFace();
    env.ATTENDANCE_RATE_LIMIT_MAX = 1000;
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });
  stubFace(MISMATCH);

  const { accessToken, deviceId } = await readyStudent();
  const base = { token: accessToken, deviceId, position: INSIDE, liveness: LIVENESS };

  env.ATTENDANCE_RATE_LIMIT_MAX = 2;
  const first = await checkIn(base);
  const second = await checkIn(base);
  const third = await checkIn(base);
  assert.equal(first.status, 403);
  assert.equal(second.status, 403);
  assert.equal(third.status, 429);
  assert.equal(third.body.error.code, 'RATE_LIMITED');

  // Akun lain tidak ikut terkena limit.
  const other = await createUser({ name: 'Lain', email: 'lain@sekolah.sch.id', role: 'siswa' });
  await enrollFakeFace(other);
  const otherAuth = await loginAs(other);
  const otherRes = await checkIn({
    token: otherAuth.accessToken,
    deviceId: otherAuth.deviceId,
    position: INSIDE,
    liveness: LIVENESS,
  });
  assert.equal(otherRes.status, 403);
});
