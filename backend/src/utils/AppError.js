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

  static unauthorized(message = 'Tidak terautentikasi', code = 'UNAUTHORIZED') {
    return new AppError(401, message, code);
  }

  static forbidden(message = 'Akses ditolak', code = 'FORBIDDEN') {
    return new AppError(403, message, code);
  }

  static notFound(message = 'Data tidak ditemukan', code = 'NOT_FOUND') {
    return new AppError(404, message, code);
  }

  static conflict(message, code = 'CONFLICT') {
    return new AppError(409, message, code);
  }

  static tooManyRequests(message = 'Terlalu banyak permintaan', code = 'RATE_LIMITED') {
    return new AppError(429, message, code);
  }

  static internal(message = 'Terjadi kesalahan pada server', code = 'INTERNAL_ERROR') {
    return new AppError(500, message, code);
  }
}

module.exports = AppError;
