'use strict';

const express = require('express');
const multer = require('multer');

const faceService = require('./face.service');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { attendanceLimiter } = require('../../middlewares/rateLimit');
const { PERMISSIONS: P } = require('../../constants/permissions');

const router = express.Router();

/** Upload foto wajah (JPEG) ke memori — foto tidak pernah disimpan ke disk. */
const photoUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: faceService.MAX_IMAGE_BYTES, files: faceService.MAX_ENROLL_SAMPLES },
  fileFilter: (req, file, callback) => {
    if (file.mimetype === 'image/jpeg') return callback(null, true);
    return callback(AppError.badRequest('Format foto harus JPEG', 'INVALID_IMAGE'));
  },
});

const objectIdPattern = /^[a-fA-F0-9]{24}$/;

/** Status pendaftaran wajah milik sendiri. */
router.get(
  '/status',
  requireAuth,
  asyncHandler(async (req, res) => {
    const face = await faceService.getStatus(req.user._id);
    return sendSuccess(res, { face });
  }),
);

/**
 * Daftarkan (atau ganti) wajah sendiri dari beberapa foto.
 * Field multipart: `photos` (3–5 file JPEG, masing-masing satu wajah).
 */
router.post(
  '/enroll',
  requireAuth,
  requirePermissions(P.ATTENDANCE_CHECKIN),
  attendanceLimiter,
  photoUpload.array('photos', faceService.MAX_ENROLL_SAMPLES),
  asyncHandler(async (req, res) => {
    const files = Array.isArray(req.files) ? req.files : [];
    const face = await faceService.enroll(
      req.user._id,
      files.map((file) => file.buffer),
      { actorId: req.user._id },
    );

    await audit.record({
      actor: req.user,
      req,
      action: 'face.enroll',
      targetType: 'user',
      targetId: req.user._id,
      targetLabel: req.user.name,
      metadata: { sampleCount: face.sampleCount },
    });
    return sendSuccess(res, { face }, 201);
  }),
);

/** Hapus wajah sendiri (wajib daftar ulang sebelum absen). */
router.delete(
  '/me',
  requireAuth,
  asyncHandler(async (req, res) => {
    const removed = await faceService.reset(req.user._id);
    if (removed) {
      await audit.record({
        actor: req.user,
        req,
        action: 'face.reset',
        targetType: 'user',
        targetId: req.user._id,
        targetLabel: req.user.name,
      });
    }
    return sendSuccess(res, { removed, face: { registered: false, sampleCount: 0 } });
  }),
);

/** Admin menghapus wajah pengguna (mis. wajah berubah drastis). */
router.delete(
  '/:userId',
  requireAuth,
  requirePermissions(P.USERS_UPDATE),
  asyncHandler(async (req, res) => {
    const { userId } = req.params;
    if (!objectIdPattern.test(userId)) {
      throw AppError.badRequest('Format ID tidak valid', 'INVALID_ID');
    }
    const removed = await faceService.reset(userId);
    if (removed) {
      await audit.record({
        actor: req.user,
        req,
        action: 'face.reset',
        targetType: 'user',
        targetId: userId,
        metadata: { byAdmin: true },
      });
    }
    return sendSuccess(res, { removed });
  }),
);

module.exports = router;
