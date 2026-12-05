'use strict';

const express = require('express');
const { z } = require('zod');

const Class = require('./class.model');
const classService = require('./class.service');
const audit = require('../audit/audit.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions, requireAnyPermission } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { PERMISSIONS: P } = require('../../constants/permissions');

const router = express.Router();

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid');

const createClassSchema = z.object({
  name: z.string().trim().min(2, 'Nama kelas minimal 2 karakter').max(60),
  level: z.string().trim().max(10).optional(),
  major: z.string().trim().max(40).optional(),
  academicYear: z.string().trim().max(20).optional(),
  waliKelasId: objectId.nullable().optional(),
  capacity: z.coerce.number().int().min(1).max(100).optional(),
});

const updateClassSchema = createClassSchema.partial().extend({
  isActive: z.boolean().optional(),
});

const listQuerySchema = z.object({
  includeInactive: z.enum(['true', 'false']).optional(),
  search: z.string().trim().max(60).optional(),
});

/** Daftar kelas aktif — dipakai saat onboarding akun (tanpa autentikasi). */
router.get(
  '/',
  asyncHandler(async (req, res) => {
    const classes = await Class.find({ isActive: true }).sort({ name: 1 });
    return sendSuccess(res, { classes: classes.map((item) => item.toPublicJSON()) });
  }),
);

/** Daftar kelas lengkap untuk tabel admin (jumlah siswa, wali kelas, nonaktif). */
router.get(
  '/all',
  requireAuth,
  requirePermissions(P.CLASSES_READ),
  validate(listQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const classes = await classService.listClasses({
      includeInactive: req.query.includeInactive === 'true',
      search: req.query.search,
    });
    return sendSuccess(res, { classes });
  }),
);

router.get(
  '/:id/students',
  requireAuth,
  requireAnyPermission(P.USERS_READ, P.ATTENDANCE_READ_CLASS),
  asyncHandler(async (req, res) => {
    const result = await classService.listStudents(req.user, req.params.id);
    return sendSuccess(res, result);
  }),
);

router.post(
  '/',
  requireAuth,
  requirePermissions(P.CLASSES_MANAGE),
  validate(createClassSchema),
  asyncHandler(async (req, res) => {
    const schoolClass = await classService.createClass(req.body, req, audit);
    return sendSuccess(res, { class: schoolClass.toPublicJSON({ studentCount: 0 }) }, 201);
  }),
);

router.patch(
  '/:id',
  requireAuth,
  requirePermissions(P.CLASSES_MANAGE),
  validate(updateClassSchema),
  asyncHandler(async (req, res) => {
    const schoolClass = await classService.updateClass(req.params.id, req.body, req, audit);
    return sendSuccess(res, { class: schoolClass.toPublicJSON() });
  }),
);

router.delete(
  '/:id',
  requireAuth,
  requirePermissions(P.CLASSES_MANAGE),
  asyncHandler(async (req, res) => {
    const result = await classService.deleteClass(req.params.id, req, audit);
    return sendSuccess(res, {
      message:
        result.mode === 'deactivated'
          ? 'Kelas dinonaktifkan karena masih memiliki siswa'
          : 'Kelas dihapus',
      ...result,
    });
  }),
);

module.exports = router;
