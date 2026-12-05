'use strict';

const multer = require('multer');

const MAX_UPLOAD_BYTES = 2 * 1024 * 1024; // 2 MB

/** Upload file ke memori (buffer) — dipakai untuk impor Excel. */
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 },
});

module.exports = { upload, MAX_UPLOAD_BYTES };
