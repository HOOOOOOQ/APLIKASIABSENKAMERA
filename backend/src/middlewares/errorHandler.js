'use strict';

const mongoose = require('mongoose');
const AppError = require('../utils/AppError');
const env = require('../config/env');
const logger = require('../config/logger');

function notFoundHandler(req, res, next) {
  next(
    AppError.notFound(
      `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan`,
      'ENDPOINT_NOT_FOUND',
    ),
  );
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  let statusCode = err.statusCode || 500;
  let code = err.code || 'INTERNAL_ERROR';
  let message = err.message || 'Terjadi kesalahan pada server';
  let details = err.details || null;

  if (err instanceof mongoose.Error.CastError) {
    statusCode = 400;
    code = 'INVALID_ID';
    message = 'Format ID tidak valid';
  } else if (err instanceof mongoose.Error.ValidationError) {
    statusCode = 400;
    code = 'VALIDATION_ERROR';
    message = Object.values(err.errors)
      .map((e) => e.message)
      .join(', ');
  } else if (err.code === 11000) {
    statusCode = 409;
    code = 'DUPLICATE_KEY';
    const fields = Object.keys(err.keyPattern || {});
    message = fields.length ? `Data sudah digunakan: ${fields.join(', ')}` : 'Data sudah ada';
  } else if (err.name === 'JsonWebTokenError' || err.name === 'TokenExpiredError') {
    statusCode = 401;
    code = 'INVALID_TOKEN';
    message = 'Token tidak valid atau kedaluwarsa';
  } else if (err.type === 'entity.parse.failed') {
    statusCode = 400;
    code = 'INVALID_JSON';
    message = 'Body JSON tidak valid';
  } else if (err.name === 'MulterError') {
    statusCode = 400;
    code = 'UPLOAD_ERROR';
    message =
      err.code === 'LIMIT_FILE_SIZE'
        ? 'Ukuran file melebihi batas yang ditentukan'
        : `Upload gagal: ${err.message}`;
  }

  if (statusCode >= 500) {
    logger.error(err.stack || err);
    if (env.NODE_ENV === 'production') message = 'Terjadi kesalahan pada server';
    details = null;
  }

  res.status(statusCode).json({
    success: false,
    error: {
      code,
      message,
      ...(details ? { details } : {}),
    },
  });
}

module.exports = { notFoundHandler, errorHandler };
