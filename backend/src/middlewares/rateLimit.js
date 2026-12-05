'use strict';

const rateLimit = require('express-rate-limit');
const env = require('../config/env');

const jsonMessage = (message) => ({
  success: false,
  error: { code: 'RATE_LIMITED', message },
});

/** Membuat middleware rate limit dengan amplop error yang konsisten. */
function createLimiter({ windowMs, limit, message, skipSuccessfulRequests = false }) {
  return rateLimit({
    windowMs,
    limit,
    standardHeaders: true,
    legacyHeaders: false,
    skipSuccessfulRequests,
    message: jsonMessage(message),
  });
}

/** Rate limit umum untuk seluruh endpoint /api/v1. */
const apiLimiter = createLimiter({
  windowMs: env.RATE_LIMIT_WINDOW_MS,
  limit: env.RATE_LIMIT_MAX,
  message: 'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.',
});

/** Rate limit ketat untuk endpoint autentikasi (login, register, Google). */
const authLimiter = createLimiter({
  windowMs: env.RATE_LIMIT_WINDOW_MS,
  limit: env.AUTH_RATE_LIMIT_MAX,
  skipSuccessfulRequests: true,
  message: 'Terlalu banyak percobaan login. Coba lagi nanti.',
});

/** Rate limit khusus OTP (mencegah brute-force & spam email). */
const otpLimiter = createLimiter({
  windowMs: env.OTP_RATE_LIMIT_WINDOW_MS,
  limit: env.OTP_RATE_LIMIT_MAX,
  message: 'Terlalu banyak permintaan OTP. Coba lagi beberapa saat lagi.',
});

/**
 * Rate limit absen kamera & pendaftaran wajah, dihitung per akun (middleware
 * ini dipasang setelah requireAuth). Semua percobaan dihitung — termasuk yang
 * berhasil — supaya verifikasi wajah tidak bisa dicoba berulang-ulang.
 */
const attendanceLimiter = rateLimit({
  windowMs: env.ATTENDANCE_RATE_LIMIT_WINDOW_MS,
  // Dibaca saat request supaya nilainya bisa diubah saat runtime (mis. test).
  limit: () => env.ATTENDANCE_RATE_LIMIT_MAX,
  standardHeaders: true,
  legacyHeaders: false,
  keyGenerator: (req) => String(req.user?._id ?? 'anonymous'),
  message: jsonMessage('Terlalu banyak percobaan absen. Coba lagi beberapa menit lagi.'),
});

module.exports = { createLimiter, apiLimiter, authLimiter, otpLimiter, attendanceLimiter };
