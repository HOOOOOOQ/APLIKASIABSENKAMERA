'use strict';

/** Error operasional dengan status HTTP & kode mesin. */
class AppError extends Error {
  constructor(statusCode, message, code = 'APP_ERROR', details = null) {
    super(message);
    this.name = 'AppError';
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }

  static badRequest(message, code = 'BAD_REQUEST', details = null) {
    return new AppError(400, message, code, details);
  }

  static unauthorized(message = 'Tidak terautentikasi', code = 'UNAUTHORIZED', details = null) {
    return new AppError(401, message, code, details);
  }

  static forbidden(message = 'Akses ditolak', code = 'FORBIDDEN', details = null) {
    return new AppError(403, message, code, details);
  }

  static notFound(message = 'Data tidak ditemukan', code = 'NOT_FOUND', details = null) {
    return new AppError(404, message, code, details);
  }

  static conflict(message, code = 'CONFLICT', details = null) {
    return new AppError(409, message, code, details);
  }

  static tooManyRequests(message = 'Terlalu banyak permintaan', code = 'RATE_LIMITED') {
    return new AppError(429, message, code);
  }

  static internal(message = 'Terjadi kesalahan pada server', code = 'INTERNAL_ERROR') {
    return new AppError(500, message, code);
  }
}

module.exports = AppError;
