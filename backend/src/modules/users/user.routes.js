'use strict';

const express = require('express');

const controller = require('./user.controller');
const userService = require('./user.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { upload } = require('../../middlewares/upload');
const { PERMISSIONS: P } = require('../../constants/permissions');
const schemas = require('./user.validation');

const router = express.Router();

// ---------------------------------------------------------------- Profil sendiri
router.post(
  '/onboarding',
  requireAuth,
  validate(schemas.onboardingSchema),
  asyncHandler(async (req, res) => {
    const user = await userService.submitOnboarding(req.user, req.body);
    return sendSuccess(res, { user: user.toPublicJSON() });
  }),
);

router.put('/me', requireAuth, validate(schemas.updateProfileSchema), controller.updateMe);

router.put(
  '/me/password',
  requireAuth,
  validate(schemas.changePasswordSchema),
  controller.changeMyPassword,
);

// ---------------------------------------------------------------- Admin
router.get(
  '/',
  requireAuth,
  requirePermissions(P.USERS_READ),
  validate(schemas.listUsersQuerySchema, 'query'),
  controller.list,
);

router.get(
  '/stats',
  requireAuth,
  requirePermissions(P.USERS_READ),
  controller.stats,
);

router.get(
  '/export',
  requireAuth,
  requirePermissions(P.USERS_EXPORT),
  validate(schemas.listUsersQuerySchema, 'query'),
  controller.exportExcel,
);

router.get(
  '/import/template',
  requireAuth,
  requirePermissions(P.USERS_IMPORT),
  controller.importTemplate,
);

router.post(
  '/import',
  requireAuth,
  requirePermissions(P.USERS_IMPORT),
  upload.single('file'),
  controller.importExcel,
);

router.get('/:id', requireAuth, requirePermissions(P.USERS_READ), controller.detail);

router.patch(
  '/:id',
  requireAuth,
  requirePermissions(P.USERS_UPDATE),
  validate(schemas.updateUserSchema),
  controller.update,
);

router.patch(
  '/:id/status',
  requireAuth,
  requirePermissions(P.USERS_APPROVE),
  validate(schemas.changeStatusSchema),
  controller.changeStatus,
);

router.delete('/:id', requireAuth, requirePermissions(P.USERS_DELETE), controller.remove);

module.exports = router;
