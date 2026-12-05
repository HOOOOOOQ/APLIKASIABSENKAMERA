'use strict';

const rateLimit = require('express-rate-limit');
const env = require('../config/env');

const jsonMessage = (message) => ({
  success: false,
  error: { code: 'RATE_LIMITED', message },
});

/** Rate limit umum untuk seluruh endpoint /api/v1. */
const apiLimiter = rateLimit({
  windowMs: env.RATE_LIMIT_WINDOW_MS,
  limit: env.RATE_LIMIT_MAX,
  standardHeaders: true,
  legacyHeaders: false,
  message: jsonMessage('Terlalu banyak permintaan. Coba lagi beberapa saat lagi.'),
});

/** Rate limit ketat untuk endpoint autentikasi (login, register, Google). */
const authLimiter = rateLimit({
  windowMs: env.RATE_LIMIT_WINDOW_MS,
  limit: env.AUTH_RATE_LIMIT_MAX,
  standardHeaders: true,
  legacyHeaders: false,
  skipSuccessfulRequests: true,
  message: jsonMessage('Terlalu banyak percobaan login. Coba lagi nanti.'),
});

/** Rate limit khusus OTP (mencegah brute-force & spam email). */
const otpLimiter = rateLimit({
  windowMs: 10 * 60 * 1000,
  limit: 5,
  standardHeaders: true,
  legacyHeaders: false,
  message: jsonMessage('Terlalu banyak permintaan OTP. Coba lagi dalam 10 menit.'),
});

module.exports = { apiLimiter, authLimiter, otpLimiter };
