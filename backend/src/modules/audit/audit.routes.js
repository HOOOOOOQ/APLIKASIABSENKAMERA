'use strict';

const express = require('express');
const { z } = require('zod');

const audit = require('./audit.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { PERMISSIONS } = require('../../constants/permissions');

const router = express.Router();

const dateString = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format tanggal harus YYYY-MM-DD')
  .optional();

const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(25),
  actorId: z.string().regex(/^[a-fA-F0-9]{24}$/).optional(),
  action: z.string().trim().max(60).optional(),
  targetType: z.string().trim().max(40).optional(),
  from: dateString,
  to: dateString,
});

router.get(
  '/',
  requireAuth,
  requirePermissions(PERMISSIONS.AUDIT_READ),
  validate(listQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const result = await audit.list(req.query);
    return sendSuccess(res, result);
  }),
);

router.get(
  '/actions',
  requireAuth,
  requirePermissions(PERMISSIONS.AUDIT_READ),
  asyncHandler(async (req, res) => {
    const actions = await audit.listActions();
    return sendSuccess(res, { actions: actions.sort() });
  }),
);

module.exports = router;
