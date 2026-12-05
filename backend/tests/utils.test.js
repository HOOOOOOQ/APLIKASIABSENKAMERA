'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  durationToMs,
  signAccessToken,
  verifyAccessToken,
  signRefreshToken,
  verifyRefreshToken,
  hashToken,
  accessTokenExpiresInSeconds,
  refreshTokenExpiryDate,
} = require('../src/utils/jwt');
const { generateOtp, hashOtp, timingSafeEqualHex } = require('../src/utils/otp');
const { detectPlatform, parseDeviceName } = require('../src/utils/userAgent');
const { onboardingSchema } = require('../src/modules/users/user.validation');

test('durationToMs mengonversi satuan waktu', () => {
  assert.equal(durationToMs('30s'), 30 * 1000);
  assert.equal(durationToMs('15m'), 15 * 60 * 1000);
  assert.equal(durationToMs('2h'), 2 * 60 * 60 * 1000);
  assert.equal(durationToMs('30d'), 30 * 24 * 60 * 60 * 1000);
  assert.equal(durationToMs('tidak valid'), 30 * 24 * 60 * 60 * 1000);
  assert.equal(accessTokenExpiresInSeconds(), 900);
  assert.ok(refreshTokenExpiryDate() instanceof Date);
});

test('access & refresh token ditandatangani dan diverifikasi', () => {
  const access = signAccessToken({ sub: 'u1', sid: 's1' });
  const payload = verifyAccessToken(access);
  assert.equal(payload.sub, 'u1');
  assert.equal(payload.sid, 's1');
  assert.ok(payload.exp > payload.iat);

  const refresh = signRefreshToken({ sub: 'u1', sid: 's1' });
  assert.equal(verifyRefreshToken(refresh).sub, 'u1');

  // Setiap refresh token unik (jti) walau payload & waktunya sama.
  const refreshAgain = signRefreshToken({ sub: 'u1', sid: 's1' });
  assert.notEqual(refresh, refreshAgain);
  assert.ok(verifyRefreshToken(refresh).jti);

  // Token tidak bisa saling diverifikasi antar secret.
  assert.throws(() => verifyAccessToken(refresh));
});

test('hashToken konsisten dan tidak menyimpan plaintext', () => {
  const hash = hashToken('rahasia');
  assert.equal(hash.length, 64);
  assert.equal(hash, hashToken('rahasia'));
  assert.notEqual(hash, hashToken('rahasia2'));
});

test('OTP: 6 digit, hash, dan perbandingan waktu-tetap', () => {
  for (let i = 0; i < 20; i += 1) {
    assert.match(generateOtp(), /^[0-9]{6}$/);
  }
  assert.equal(generateOtp(4).length, 4);

  const hash = hashOtp('123456');
  assert.equal(timingSafeEqualHex(hash, hashOtp('123456')), true);
  assert.equal(timingSafeEqualHex(hash, hashOtp('654321')), false);
  assert.equal(timingSafeEqualHex(hash, 'pendek'), false);
  assert.equal(timingSafeEqualHex(null, hash), false);
});

test('deteksi platform & nama perangkat dari User-Agent', () => {
  const android =
    'Mozilla/5.0 (Linux; Android 15; Pixel 8 Build/AP3A.261105.015) AppleWebKit/537.36';
  assert.equal(detectPlatform(android), 'android');
  assert.equal(parseDeviceName(android), 'Pixel 8 • Android 15');

  const iphone =
    'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15';
  assert.equal(detectPlatform(iphone), 'ios');
  assert.equal(parseDeviceName(iphone), 'iPhone • iOS 18.1');

  assert.equal(detectPlatform('SmartAbsen/1.0.0 (mobile)'), 'mobile');
  assert.equal(parseDeviceName('SmartAbsen/1.0.0 (mobile)'), 'SmartAbsen Mobile v1.0.0');
  assert.equal(parseDeviceName(''), 'Perangkat tidak dikenal');
});

test('onboardingSchema memvalidasi data per peran', () => {
  const siswa = onboardingSchema.safeParse({
    requestedRole: 'siswa',
    nis: '2201001',
    classId: '665f1c2b9a1b2c3d4e5f6a7b',
    phone: '081234567890',
  });
  assert.equal(siswa.success, true);
  assert.equal(siswa.data.classId, '665f1c2b9a1b2c3d4e5f6a7b');

  // Siswa tanpa NIS / kelas ditolak.
  const siswaTanpaNis = onboardingSchema.safeParse({
    requestedRole: 'siswa',
    phone: '081234567890',
  });
  assert.equal(siswaTanpaNis.success, false);

  // Guru wajib NIP.
  const guru = onboardingSchema.safeParse({
    requestedRole: 'guru_mapel',
    nip: '198705122011012001',
    phone: '+6281234567890',
  });
  assert.equal(guru.success, true);

  const guruTanpaNip = onboardingSchema.safeParse({
    requestedRole: 'guru_mapel',
    phone: '081234567890',
  });
  assert.equal(guruTanpaNip.success, false);

  // Orang tua wajib NIS anak.
  const ortu = onboardingSchema.safeParse({
    requestedRole: 'orang_tua',
    childNis: '2201001',
    phone: '081234567890',
  });
  assert.equal(ortu.success, true);

  // Role admin tidak boleh dipilih sendiri.
  const admin = onboardingSchema.safeParse({
    requestedRole: 'super_admin',
    phone: '081234567890',
  });
  assert.equal(admin.success, false);

  // Nomor HP tidak valid.
  const hpSalah = onboardingSchema.safeParse({
    requestedRole: 'guru_bk',
    nip: '198705122011012001',
    phone: '123',
  });
  assert.equal(hpSalah.success, false);
});
