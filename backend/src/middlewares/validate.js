'use strict';

const AppError = require('../utils/AppError');

/**
 * Validasi request dengan skema Zod.
 * Hasil parse menggantikan req[source] sehingga handler hanya melihat data bersih.
 */
const validate = (schema, source = 'body') => (req, res, next) => {
  const result = schema.safeParse(req[source]);
  if (!result.success) {
    const details = result.error.issues.map((issue) => ({
      field: issue.path.join('.'),
      message: issue.message,
    }));
    return next(
      new AppError(
        400,
        details[0]?.message || 'Data tidak valid',
        'VALIDATION_ERROR',
        details,
      ),
    );
  }
  req[source] = result.data;
  return next();
};

module.exports = { validate };
