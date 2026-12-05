'use strict';

const express = require('express');
const { z } = require('zod');

const roleService = require('./role.service');
const audit = require('../audit/audit.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requireRoles } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');

const router = express.Router();

const updateRoleSchema = z.object({
  label: z.string().trim().min(2).max(80).optional(),
  description: z.string().trim().max(300).optional(),
  permissions: z.array(z.string().trim().min(1)).max(100).optional(),
});

/** Daftar role beserta permission-nya (untuk UI admin & gating menu). */
router.get(
  '/',
  requireAuth,
  asyncHandler(async (req, res) => {
    const roles = await roleService.listRoles();
    return sendSuccess(res, { roles });
  }),
);

router.patch(
  '/:name',
  requireAuth,
  requireRoles('super_admin'),
  validate(updateRoleSchema),
  asyncHandler(async (req, res) => {
    const role = await roleService.updateRole(req.params.name, req.body);
    await audit.record({
      actor: req.user,
      req,
      action: 'role.update',
      targetType: 'role',
      targetLabel: role.name,
      metadata: { permissions: role.permissions.length },
    });
    return sendSuccess(res, { role });
  }),
);

module.exports = router;
