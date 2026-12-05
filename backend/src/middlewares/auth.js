'use strict';

const AppError = require('../utils/AppError');
const { verifyAccessToken } = require('../utils/jwt');
const User = require('../modules/users/user.model');

/**
 * Middleware autentikasi: memverifikasi JWT access token dan memuat user.
 * Menambahkan `req.user` (dokumen Mongoose) dan `req.sessionId`.
 */
async function requireAuth(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    if (!header.startsWith('Bearer ')) {
      return next(AppError.unauthorized('Token tidak ditemukan', 'NO_TOKEN'));
    }

    const token = header.slice(7).trim();
    let payload;
    try {
      payload = verifyAccessToken(token);
    } catch (error) {
      const message =
        error.name === 'TokenExpiredError' ? 'Token kedaluwarsa' : 'Token tidak valid';
      return next(AppError.unauthorized(message, 'INVALID_TOKEN'));
    }

    // Token dengan purpose khusus (mis. reset password) bukan access token.
    if (payload.purpose) {
      return next(AppError.unauthorized('Token tidak valid', 'INVALID_TOKEN'));
    }

    const user = await User.findById(payload.sub);
    if (!user) {
      return next(AppError.unauthorized('Pengguna tidak ditemukan', 'USER_NOT_FOUND'));
    }
    if (user.status === 'suspended') {
      return next(AppError.forbidden('Akun ditangguhkan oleh admin', 'ACCOUNT_SUSPENDED'));
    }

    req.user = user;
    req.sessionId = payload.sid || null;
    return next();
  } catch (error) {
    return next(error);
  }
}

module.exports = { requireAuth };
