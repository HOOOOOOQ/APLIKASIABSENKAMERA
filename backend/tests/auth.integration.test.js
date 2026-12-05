'use strict';

/**
 * Test integrasi alur autentikasi (butuh MongoDB).
 * Dijalankan otomatis oleh CI; di lokal dilewati bila MONGODB_URI tidak diisi.
 *
 *   MONGODB_URI=mongodb://127.0.0.1:27017/smartabsen_test npm test
 */
require('./setup');
process.env.OTP_DEBUG = 'true';

const test = require('node:test');
const assert = require('node:assert/strict');
const mongoose = require('mongoose');
const request = require('supertest');

const { createApp } = require('../src/app');
const { connectDatabase, disconnectDatabase } = require('../src/config/database');
const Class = require('../src/modules/classes/class.model');

const hasDb = Boolean(process.env.MONGODB_URI);
const app = createApp();

const EMAIL = 'budi@sekolah.sch.id';
const PASSWORD = 'rahasia123';

test(
  'alur auth end-to-end: register -> me -> onboarding -> refresh -> logout',
  { skip: !hasDb },
  async (t) => {
    await connectDatabase();
    await mongoose.connection.dropDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    const schoolClass = await Class.create({ name: 'X IPA 1', level: 'X', major: 'IPA' });

    // 1. Daftar
    const register = await request(app).post('/api/v1/auth/register').send({
      name: 'Budi Santoso',
      email: EMAIL,
      password: PASSWORD,
    });
    assert.equal(register.status, 201);
    assert.equal(register.body.data.user.status, 'pending');
    assert.equal(register.body.data.user.needsOnboarding, true);
    assert.equal(register.body.data.isNewUser, true);
    const { accessToken, refreshToken } = register.body.data.tokens;
    assert.ok(accessToken && refreshToken);

    // 2. Email duplikat ditolak
    const duplicate = await request(app).post('/api/v1/auth/register').send({
      name: 'Budi Lain',
      email: EMAIL,
      password: PASSWORD,
    });
    assert.equal(duplicate.status, 409);
    assert.equal(duplicate.body.error.code, 'EMAIL_TAKEN');

    // 3. Profil
    const me = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${accessToken}`);
    assert.equal(me.status, 200);
    assert.equal(me.body.data.user.email, EMAIL);

    // 4. Daftar kelas (publik) & onboarding
    const classes = await request(app).get('/api/v1/classes');
    assert.equal(classes.status, 200);
    assert.equal(classes.body.data.classes[0].name, 'X IPA 1');

    const onboarding = await request(app)
      .post('/api/v1/users/onboarding')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        requestedRole: 'siswa',
        nis: '2201001',
        classId: schoolClass._id.toString(),
        phone: '081234567890',
      });
    assert.equal(onboarding.status, 200);
    assert.equal(onboarding.body.data.user.needsOnboarding, false);
    assert.equal(onboarding.body.data.user.requestedRole, 'siswa');
    assert.equal(onboarding.body.data.user.class.name, 'X IPA 1');

    // 5. Login dengan password salah / benar
    const wrong = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: EMAIL, password: 'salahsekali123' });
    assert.equal(wrong.status, 401);
    assert.equal(wrong.body.error.code, 'INVALID_CREDENTIALS');

    const login = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: EMAIL, password: PASSWORD });
    assert.equal(login.status, 200);
    assert.equal(login.body.data.user.nis, '2201001');

    // 6. Refresh token (rotasi) — token lama tidak boleh dipakai lagi
    const refresh = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: login.body.data.tokens.refreshToken });
    assert.equal(refresh.status, 200);
    const newRefreshToken = refresh.body.data.tokens.refreshToken;
    assert.notEqual(newRefreshToken, login.body.data.tokens.refreshToken);

    const reuse = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: login.body.data.tokens.refreshToken });
    assert.equal(reuse.status, 401);

    // 7. Aturan 1 akun = 1 perangkat: login baru mencabut sesi lain, sehingga
    //    hanya sesi login terakhir yang aktif (sesi register sudah dicabut).
    const registerSession = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken });
    assert.equal(registerSession.status, 401);
    assert.equal(registerSession.body.error.code, 'SESSION_REVOKED');

    const sessions = await request(app)
      .get('/api/v1/auth/sessions')
      .set('Authorization', `Bearer ${refresh.body.data.tokens.accessToken}`);
    assert.equal(sessions.status, 200);
    assert.equal(sessions.body.data.sessions.length, 1);

    const logoutAll = await request(app)
      .post('/api/v1/auth/logout-all')
      .set('Authorization', `Bearer ${refresh.body.data.tokens.accessToken}`);
    assert.equal(logoutAll.status, 200);
    assert.equal(logoutAll.body.data.revoked, 1);

    const afterLogout = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: newRefreshToken });
    assert.equal(afterLogout.status, 401);
  },
);

test(
  'lupa password: OTP -> reset -> login dengan password baru',
  { skip: !hasDb },
  async (t) => {
    await connectDatabase();
    await mongoose.connection.dropDatabase();
    t.after(async () => {
      await mongoose.connection.dropDatabase();
      await disconnectDatabase();
    });

    await request(app).post('/api/v1/auth/register').send({
      name: 'Siti Aminah',
      email: 'siti@sekolah.sch.id',
      password: PASSWORD,
    });

    // Email tidak terdaftar tetap 200 (tidak membocorkan keberadaan akun).
    const unknown = await request(app)
      .post('/api/v1/auth/forgot-password')
      .send({ email: 'tidakada@sekolah.sch.id' });
    assert.equal(unknown.status, 200);
    assert.equal(unknown.body.data.debugOtp, undefined);

    const forgot = await request(app)
      .post('/api/v1/auth/forgot-password')
      .send({ email: 'siti@sekolah.sch.id' });
    assert.equal(forgot.status, 200);
    const otp = forgot.body.data.debugOtp;
    assert.match(otp, /^[0-9]{6}$/);

    // OTP salah
    const wrongOtp = await request(app)
      .post('/api/v1/auth/verify-otp')
      .send({ email: 'siti@sekolah.sch.id', otp: '000000' });
    assert.equal(wrongOtp.status, 400);
    assert.equal(wrongOtp.body.error.code, 'OTP_INVALID');

    const verify = await request(app)
      .post('/api/v1/auth/verify-otp')
      .send({ email: 'siti@sekolah.sch.id', otp });
    assert.equal(verify.status, 200);
    const { resetToken } = verify.body.data;

    // Token biasa tidak boleh dipakai sebagai reset token.
    const misuse = await request(app).post('/api/v1/auth/reset-password').send({
      resetToken: 'bukan-token-reset',
      newPassword: 'barubaru123',
    });
    assert.equal(misuse.status, 401);

    const reset = await request(app).post('/api/v1/auth/reset-password').send({
      resetToken,
      newPassword: 'barubaru123',
    });
    assert.equal(reset.status, 200);

    // Password lama tidak berlaku, password baru berlaku.
    const oldLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'siti@sekolah.sch.id', password: PASSWORD });
    assert.equal(oldLogin.status, 401);

    const newLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'siti@sekolah.sch.id', password: 'barubaru123' });
    assert.equal(newLogin.status, 200);
  },
);
