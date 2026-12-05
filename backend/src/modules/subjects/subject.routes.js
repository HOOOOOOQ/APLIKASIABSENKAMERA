'use strict';

const express = require('express');
const { z } = require('zod');

const Subject = require('./subject.model');
const User = require('../users/user.model');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { PERMISSIONS: P } = require('../../constants/permissions');
const { TEACHER_ROLES } = require('../../constants/roles');

const router = express.Router();

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid');

const createSubjectSchema = z.object({
  code: z.string().trim().min(2, 'Kode minimal 2 karakter').max(12),
  name: z.string().trim().min(2, 'Nama minimal 2 karakter').max(80),
  description: z.string().trim().max(300).optional(),
  teacherIds: z.array(objectId).max(20).optional(),
});

const updateSubjectSchema = createSubjectSchema.partial().extend({
  isActive: z.boolean().optional(),
});

const listQuerySchema = z.object({
  includeInactive: z.enum(['true', 'false']).optional(),
  search: z.string().trim().max(60).optional(),
});

async function assertTeachers(teacherIds) {
  if (!teacherIds || teacherIds.length === 0) return;
  const teachers = await User.find({ _id: { $in: teacherIds } }).select('role');
  if (teachers.length !== teacherIds.length) {
    throw AppError.notFound('Sebagian guru tidak ditemukan', 'USER_NOT_FOUND');
  }
  const invalid = teachers.filter((teacher) => !TEACHER_ROLES.includes(teacher.role));
  if (invalid.length > 0) {
    throw AppError.badRequest('Pengajar harus berstatus guru', 'INVALID_TEACHER');
  }
}

router.get(
  '/',
  requireAuth,
  requirePermissions(P.SUBJECTS_READ),
  validate(listQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const filter = {};
    if (req.query.includeInactive !== 'true') filter.isActive = true;
    if (req.query.search) {
      const rx = new RegExp(req.query.search.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
      filter.$or = [{ name: rx }, { code: rx }];
    }

    const subjects = await Subject.find(filter)
      .populate('teacherIds', 'name email')
      .sort({ name: 1 });
    return sendSuccess(res, { subjects: subjects.map((item) => item.toPublicJSON()) });
  }),
);

router.post(
  '/',
  requireAuth,
  requirePermissions(P.SUBJECTS_MANAGE),
  validate(createSubjectSchema),
  asyncHandler(async (req, res) => {
    const exists = await Subject.findOne({ code: req.body.code.toUpperCase() });
    if (exists) throw AppError.conflict('Kode mata pelajaran sudah digunakan', 'SUBJECT_TAKEN');
    await assertTeachers(req.body.teacherIds);

    const subject = await Subject.create({
      code: req.body.code,
      name: req.body.name,
      description: req.body.description ?? '',
      teacherIds: req.body.teacherIds ?? [],
    });
    await subject.populate('teacherIds', 'name email');

    await audit.record({
      actor: req.user,
      req,
      action: 'subject.create',
      targetType: 'subject',
      targetId: subject._id,
      targetLabel: `${subject.code} - ${subject.name}`,
    });
    return sendSuccess(res, { subject: subject.toPublicJSON() }, 201);
  }),
);

router.patch(
  '/:id',
  requireAuth,
  requirePermissions(P.SUBJECTS_MANAGE),
  validate(updateSubjectSchema),
  asyncHandler(async (req, res) => {
    const subject = await Subject.findById(req.params.id);
    if (!subject) throw AppError.notFound('Mata pelajaran tidak ditemukan', 'SUBJECT_NOT_FOUND');

    if (req.body.code && req.body.code.toUpperCase() !== subject.code) {
      const clash = await Subject.findOne({
        code: req.body.code.toUpperCase(),
        _id: { $ne: subject._id },
      });
      if (clash) throw AppError.conflict('Kode mata pelajaran sudah digunakan', 'SUBJECT_TAKEN');
    }
    if (req.body.teacherIds) await assertTeachers(req.body.teacherIds);

    for (const field of ['code', 'name', 'description', 'teacherIds', 'isActive']) {
      if (req.body[field] !== undefined) subject[field] = req.body[field];
    }
    await subject.save();
    await subject.populate('teacherIds', 'name email');

    await audit.record({
      actor: req.user,
      req,
      action: 'subject.update',
      targetType: 'subject',
      targetId: subject._id,
      targetLabel: `${subject.code} - ${subject.name}`,
      metadata: { fields: Object.keys(req.body) },
    });
    return sendSuccess(res, { subject: subject.toPublicJSON() });
  }),
);

/** Nonaktifkan (soft delete) supaya jadwal & absensi lama tetap utuh. */
router.delete(
  '/:id',
  requireAuth,
  requirePermissions(P.SUBJECTS_MANAGE),
  asyncHandler(async (req, res) => {
    const subject = await Subject.findById(req.params.id);
    if (!subject) throw AppError.notFound('Mata pelajaran tidak ditemukan', 'SUBJECT_NOT_FOUND');

    subject.isActive = false;
    await subject.save();

    await audit.record({
      actor: req.user,
      req,
      action: 'subject.delete',
      targetType: 'subject',
      targetId: subject._id,
      targetLabel: `${subject.code} - ${subject.name}`,
    });
    return sendSuccess(res, { message: 'Mata pelajaran dinonaktifkan' });
  }),
);

module.exports = router;
