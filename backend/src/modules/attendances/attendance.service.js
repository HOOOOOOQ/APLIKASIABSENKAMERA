'use strict';

const env = require('../../config/env');
const AppError = require('../../utils/AppError');
const Attendance = require('./attendance.model');
const faceService = require('../faces/face.service');
const settingService = require('../settings/setting.service');
const {
  isValidCoordinate,
  isGeofenceConfigured,
  distanceToGeofence,
} = require('../../utils/geo');
const {
  schoolNow,
  parseTimeToMinutes,
  isWithinWindow,
  attendancePhase,
  resolveCheckInStatus,
} = require('../../utils/schoolTime');

const LIVENESS_TYPES = ['blink', 'turn_left', 'turn_right', 'smile'];
const MIN_LIVENESS_CHALLENGES = 2;
const PRESENT_STATUSES = ['hadir', 'terlambat'];

const requireGeofence = () => env.ATTENDANCE_REQUIRE_GEOFENCE === 'true';
const enforceTimeWindow = () => env.ATTENDANCE_ENFORCE_TIME_WINDOW === 'true';

/** Koordinat dari body multipart (angka dikirim sebagai string). */
function normalizePosition(body = {}) {
  const latitude = Number(body.latitude);
  const longitude = Number(body.longitude);
  if (body.latitude === undefined || body.longitude === undefined) {
    throw AppError.badRequest('Koordinat GPS wajib dikirim', 'INVALID_COORDINATE');
  }
  if (!isValidCoordinate(latitude, longitude)) {
    throw AppError.badRequest('Koordinat GPS tidak valid', 'INVALID_COORDINATE');
  }

  let accuracy = null;
  if (body.accuracy !== undefined && body.accuracy !== null && body.accuracy !== '') {
    accuracy = Number(body.accuracy);
    if (!Number.isFinite(accuracy) || accuracy < 0) {
      throw AppError.badRequest('Akurasi GPS tidak valid', 'INVALID_COORDINATE');
    }
  }
  return { latitude, longitude, accuracy };
}

function assertAccuracy(position) {
  if (position.accuracy === null) return;
  if (position.accuracy > env.ATTENDANCE_MAX_GPS_ACCURACY_M) {
    throw AppError.badRequest(
      `Akurasi GPS terlalu rendah (${Math.round(position.accuracy)} m). Tunggu sampai sinyal GPS stabil.`,
      'GPS_ACCURACY_LOW',
      {
        accuracy: Math.round(position.accuracy),
        maxAccuracy: env.ATTENDANCE_MAX_GPS_ACCURACY_M,
      },
    );
  }
}

/** Menolak absen di luar radius geofence sekolah. */
function assertGeofence(position, geofence) {
  if (!isGeofenceConfigured(geofence)) {
    if (requireGeofence()) {
      throw new AppError(
        503,
        'Titik geofence sekolah belum diatur. Hubungi admin sekolah.',
        'GEOFENCE_NOT_CONFIGURED',
      );
    }
    return { configured: false, distanceMeters: null };
  }

  const distanceMeters = distanceToGeofence(position, geofence);
  const radiusMeters = Number(geofence.radiusMeters);
  if (distanceMeters > radiusMeters) {
    throw AppError.forbidden(
      `Kamu berada ${Math.round(distanceMeters)} m dari sekolah (batas ${radiusMeters} m).`,
      'OUTSIDE_GEOFENCE',
      { distanceMeters: Math.round(distanceMeters), radiusMeters },
    );
  }
  return { configured: true, distanceMeters: Math.round(distanceMeters) };
}

function assertCheckInWindow(now, attendance) {
  if (!enforceTimeWindow()) return;
  if (isWithinWindow(now.minutes, attendance.checkInStart, attendance.checkInEnd)) return;
  const before = now.minutes < parseTimeToMinutes(attendance.checkInStart);
  throw AppError.badRequest(
    before
      ? `Absen masuk baru dibuka pukul ${attendance.checkInStart}`
      : `Absen masuk sudah ditutup pukul ${attendance.checkInEnd}`,
    'CHECK_IN_WINDOW_CLOSED',
    { checkInStart: attendance.checkInStart, checkInEnd: attendance.checkInEnd, time: now.time },
  );
}

function assertCheckOutWindow(now, attendance) {
  if (!enforceTimeWindow()) return;
  if (isWithinWindow(now.minutes, attendance.checkOutStart, attendance.checkOutEnd)) return;
  const before = now.minutes < parseTimeToMinutes(attendance.checkOutStart);
  throw AppError.badRequest(
    before
      ? `Absen pulang baru dibuka pukul ${attendance.checkOutStart}`
      : `Absen pulang sudah ditutup pukul ${attendance.checkOutEnd}`,
    'CHECK_OUT_WINDOW_CLOSED',
    {
      checkOutStart: attendance.checkOutStart,
      checkOutEnd: attendance.checkOutEnd,
      time: now.time,
    },
  );
}

/**
 * Bukti liveness dari aplikasi. Validasi bentuknya saja: liveness sesungguhnya
 * dijalankan di perangkat (tantangan kedip / toleh / senyum), sehingga server
 * tidak bisa memastikan bahwa tantangan benar-benar dilakukan.
 */
function assertLiveness(liveness) {
  if (!liveness || typeof liveness !== 'object') {
    throw AppError.badRequest('Data liveness wajib dikirim', 'LIVENESS_REQUIRED');
  }
  if (liveness.passed !== true) {
    throw AppError.badRequest('Tantangan liveness belum selesai', 'LIVENESS_FAILED');
  }
  const challenges = Array.isArray(liveness.challenges) ? liveness.challenges : [];
  const types = [
    ...new Set(
      challenges
        .map((challenge) => challenge && challenge.type)
        .filter((type) => LIVENESS_TYPES.includes(type)),
    ),
  ];
  if (types.length < MIN_LIVENESS_CHALLENGES) {
    throw AppError.badRequest(
      `Minimal ${MIN_LIVENESS_CHALLENGES} tantangan liveness harus diselesaikan`,
      'LIVENESS_FAILED',
    );
  }
  return types;
}

/** Absen hanya dari perangkat yang sesi loginnya memakai deviceId yang sama. */
async function assertDevice(session, deviceId) {
  if (!deviceId) {
    throw AppError.badRequest('Header X-Device-Id wajib dikirim', 'DEVICE_ID_REQUIRED');
  }
  if (!session) {
    throw AppError.unauthorized(
      'Sesi login tidak ditemukan atau sudah dicabut. Silakan masuk kembali.',
      'SESSION_REVOKED',
    );
  }
  if (session.deviceId && session.deviceId !== deviceId) {
    throw AppError.forbidden(
      'Absen hanya bisa dilakukan dari perangkat tempat akun ini login.',
      'DEVICE_MISMATCH',
    );
  }
  if (!session.deviceId) {
    // Sesi lama (dibuat sebelum deviceId dikirim) diikat pada pemakaian pertama.
    session.deviceId = deviceId;
    await session.save();
  }
}

async function verifyFace(userId, photo) {
  if (!photo) {
    throw AppError.badRequest('Foto wajah wajib diunggah', 'PHOTO_REQUIRED');
  }
  const profile = await faceService.getProfile(userId);
  if (!profile) {
    throw AppError.badRequest(
      'Wajah belum didaftarkan. Daftarkan wajah terlebih dahulu.',
      'FACE_NOT_REGISTERED',
    );
  }
  const verification = await faceService.verifyPhoto(photo, profile.descriptors);
  if (!verification.matched) {
    throw AppError.forbidden('Wajah tidak cocok dengan yang terdaftar.', 'FACE_MISMATCH');
  }
  return verification;
}

function roundDistance(value) {
  return value === null ? null : Math.round(value);
}

/** Absen masuk: perangkat → geofence → jam → duplikat → wajah → simpan. */
async function checkIn({ user, session, deviceId, photo, position, liveness }) {
  const now = schoolNow();
  const { attendance: window, geofence } = (await settingService.getOrCreate()).toPublicJSON();

  await assertDevice(session, deviceId);
  const location = assertGeofence(position, geofence);
  assertAccuracy(position);
  assertCheckInWindow(now, window);
  const challengeTypes = assertLiveness(liveness);

  const existing = await Attendance.findOne({ userId: user._id, date: now.date, sessionId: null });
  if (existing) {
    throw AppError.conflict('Kamu sudah absen masuk hari ini', 'ALREADY_CHECKED_IN', {
      attendanceId: existing._id.toString(),
      checkInAt: existing.checkInAt,
    });
  }

  const verification = await verifyFace(user._id, photo);

  let attendance;
  try {
    attendance = await Attendance.create({
      userId: user._id,
      classId: user.classId ?? null,
      date: now.date,
      status: resolveCheckInStatus(now.minutes, window),
      checkInAt: new Date(),
      method: 'face',
      latitude: position.latitude,
      longitude: position.longitude,
      distanceMeters: roundDistance(location.distanceMeters),
      locationAccuracy: position.accuracy === null ? null : Math.round(position.accuracy),
      faceDistance: Number(verification.distance.toFixed(4)),
      livenessChallenges: challengeTypes,
      deviceId,
    });
  } catch (error) {
    if (error.code === 11000) {
      throw AppError.conflict('Kamu sudah absen masuk hari ini', 'ALREADY_CHECKED_IN');
    }
    throw error;
  }

  return { attendance, verification, location, now };
}

/** Absen pulang: wajib sudah absen masuk dan belum pernah absen pulang. */
async function checkOut({ user, session, deviceId, photo, position, liveness }) {
  const now = schoolNow();
  const { attendance: window, geofence } = (await settingService.getOrCreate()).toPublicJSON();

  await assertDevice(session, deviceId);
  const location = assertGeofence(position, geofence);
  assertAccuracy(position);
  assertCheckOutWindow(now, window);
  const challengeTypes = assertLiveness(liveness);

  const attendance = await Attendance.findOne({
    userId: user._id,
    date: now.date,
    sessionId: null,
  });
  if (!attendance) {
    throw AppError.badRequest('Kamu belum absen masuk hari ini', 'NOT_CHECKED_IN');
  }
  if (attendance.checkOutAt) {
    throw AppError.conflict('Kamu sudah absen pulang hari ini', 'ALREADY_CHECKED_OUT', {
      attendanceId: attendance._id.toString(),
      checkOutAt: attendance.checkOutAt,
    });
  }
  if (!PRESENT_STATUSES.includes(attendance.status)) {
    throw AppError.forbidden(
      'Absen pulang hanya bisa dilakukan untuk catatan hadir atau terlambat.',
      'CHECK_OUT_NOT_ALLOWED',
    );
  }

  const verification = await verifyFace(user._id, photo);

  attendance.checkOutAt = new Date();
  attendance.deviceId = deviceId;
  await attendance.save();

  return { attendance, verification, location, now, challengeTypes };
}

/** Ringkasan hari ini untuk halaman beranda aplikasi. */
async function today(user) {
  const now = schoolNow();
  const { attendance: window, geofence } = (await settingService.getOrCreate()).toPublicJSON();
  const [record, face] = await Promise.all([
    Attendance.findOne({ userId: user._id, date: now.date, sessionId: null }).populate(
      'classId',
      'name',
    ),
    faceService.getStatus(user._id),
  ]);
  const phase = attendancePhase(now.minutes, window);
  const geofenceConfigured = isGeofenceConfigured(geofence);
  const openForCheckIn = enforceTimeWindow()
    ? isWithinWindow(now.minutes, window.checkInStart, window.checkInEnd)
    : true;
  const openForCheckOut = enforceTimeWindow()
    ? isWithinWindow(now.minutes, window.checkOutStart, window.checkOutEnd)
    : true;
  const present = record ? PRESENT_STATUSES.includes(record.status) : false;

  return {
    date: now.date,
    serverTime: now.time,
    timeZone: now.timeZone,
    phase,
    window,
    maxGpsAccuracyMeters: env.ATTENDANCE_MAX_GPS_ACCURACY_M,
    geofence: {
      ...geofence,
      configured: geofenceConfigured,
      required: requireGeofence(),
    },
    face,
    attendance: record ? record.toPublicJSON() : null,
    canCheckIn: !record && face.registered && openForCheckIn && (!requireGeofence() || geofenceConfigured),
    canCheckOut: Boolean(record) && present && !record.checkOutAt && openForCheckOut,
  };
}

/** Riwayat absensi milik sendiri (terbaru lebih dulu). */
async function history(userId, { from, to, limit = 30 } = {}) {
  const filter = { userId, sessionId: null };
  if (from || to) {
    filter.date = {};
    if (from) filter.date.$gte = from;
    if (to) filter.date.$lte = to;
  }
  const items = await Attendance.find(filter)
    .sort({ date: -1 })
    .limit(limit)
    .populate('classId', 'name');
  return items.map((item) => item.toPublicJSON());
}

module.exports = {
  LIVENESS_TYPES,
  MIN_LIVENESS_CHALLENGES,
  normalizePosition,
  assertAccuracy,
  assertGeofence,
  assertCheckInWindow,
  assertCheckOutWindow,
  assertLiveness,
  assertDevice,
  verifyFace,
  checkIn,
  checkOut,
  today,
  history,
};
