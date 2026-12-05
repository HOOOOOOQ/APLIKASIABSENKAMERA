'use strict';

const express = require('express');
const { z } = require('zod');

const Schedule = require('./schedule.model');
const Class = require('../classes/class.model');
const Subject = require('../subjects/subject.model');
const User = require('../users/user.model');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { visibleClassIds } = require('../../utils/scope');
const { PERMISSIONS: P, SCHOOL_WIDE_ROLES } = require('../../constants/permissions');
const { TEACHER_ROLES } = require('../../constants/roles');

const router = express.Router();

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid');
const timeString = z
  .string()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Format jam harus HH:mm');

const createScheduleSchema = z
  .object({
    classId: objectId,
    subjectId: objectId,
    teacherId: objectId,
    dayOfWeek: z.coerce.number().int().min(1).max(7),
    startTime: timeString,
    endTime: timeString,
    room: z.string().trim().max(40).nullable().optional(),
    academicYear: z.string().trim().max(20).optional(),
    semester: z.enum(['ganjil', 'genap']).optional(),
  })
  .refine((data) => data.endTime > data.startTime, {
    path: ['endTime'],
    message: 'Jam selesai harus setelah jam mulai',
  });

const updateScheduleSchema = z
  .object({
    classId: objectId.optional(),
    subjectId: objectId.optional(),
    teacherId: objectId.optional(),
    dayOfWeek: z.coerce.number().int().min(1).max(7).optional(),
    startTime: timeString.optional(),
    endTime: timeString.optional(),
    room: z.string().trim().max(40).nullable().optional(),
    academicYear: z.string().trim().max(20).optional(),
    semester: z.enum(['ganjil', 'genap']).optional(),
    isActive: z.boolean().optional(),
  })
  .refine((data) => !(data.startTime && data.endTime) || data.endTime > data.startTime, {
    path: ['endTime'],
    message: 'Jam selesai harus setelah jam mulai',
  });

const listQuerySchema = z.object({
  classId: objectId.optional(),
  teacherId: objectId.optional(),
  dayOfWeek: z.coerce.number().int().min(1).max(7).optional(),
  academicYear: z.string().trim().max(20).optional(),
  semester: z.enum(['ganjil', 'genap']).optional(),
});

/** Memastikan tidak ada jadwal lain yang bentrok (kelas atau guru). */
async function assertNoOverlap(candidate, excludeId = null) {
  const base = {
    dayOfWeek: candidate.dayOfWeek,
    academicYear: candidate.academicYear,
    semester: candidate.semester,
    isActive: true,
    startTime: { $lt: candidate.endTime },
    endTime: { $gt: candidate.startTime },
  };
  if (excludeId) base._id = { $ne: excludeId };

  const [classClash, teacherClash] = await Promise.all([
    Schedule.findOne({ ...base, classId: candidate.classId }),
    Schedule.findOne({ ...base, teacherId: candidate.teacherId }),
  ]);
  if (classClash) {
    throw AppError.conflict('Bentrok dengan jadwal kelas lain di jam tersebut', 'SCHEDULE_CONFLICT');
  }
  if (teacherClash) {
    throw AppError.conflict('Guru sudah mengajar di jam tersebut', 'SCHEDULE_CONFLICT');
  }
}

async function assertReferences({ classId, subjectId, teacherId }) {
  const [schoolClass, subject, teacher] = await Promise.all([
    classId ? Class.findById(classId) : null,
    subjectId ? Subject.findById(subjectId) : null,
    teacherId ? User.findById(teacherId) : null,
  ]);
  if (classId && !schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');
  if (subjectId && !subject) {
    throw AppError.notFound('Mata pelajaran tidak ditemukan', 'SUBJECT_NOT_FOUND');
  }
  if (teacherId && !teacher) throw AppError.notFound('Guru tidak ditemukan', 'USER_NOT_FOUND');
  if (teacher && !TEACHER_ROLES.includes(teacher.role)) {
    throw AppError.badRequest('Pengajar harus berstatus guru', 'INVALID_TEACHER');
  }
}

router.get(
  '/',
  requireAuth,
  requirePermissions(P.SCHEDULES_READ),
  validate(listQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const filter = { isActive: true };
    if (req.query.classId) filter.classId = req.query.classId;
    if (req.query.teacherId) filter.teacherId = req.query.teacherId;
    if (req.query.dayOfWeek) filter.dayOfWeek = req.query.dayOfWeek;
    if (req.query.academicYear) filter.academicYear = req.query.academicYear;
    if (req.query.semester) filter.semester = req.query.semester;

    // Batasi jadwal yang boleh dilihat: sekolah, kelas sendiri, atau yang diajar.
    if (!SCHOOL_WIDE_ROLES.includes(req.user.role)) {
      const classIds = await visibleClassIds(req.user);
      if (req.user.role === 'orang_tua' && req.user.childNis) {
        const child = await User.findOne({ nis: req.user.childNis }).select('classId');
        if (child?.classId) classIds.push(String(child.classId));
      }
      filter.$or = [{ classId: { $in: classIds } }, { teacherId: req.user._id }];
    }

    const schedules = await Schedule.find(filter)
      .populate('classId', 'name level')
      .populate('subjectId', 'code name')
      .populate('teacherId', 'name email')
      .sort({ dayOfWeek: 1, startTime: 1 });

    return sendSuccess(res, { schedules: schedules.map((item) => item.toPublicJSON()) });
  }),
);

router.post(
  '/',
  requireAuth,
  requirePermissions(P.SCHEDULES_MANAGE),
  validate(createScheduleSchema),
  asyncHandler(async (req, res) => {
    await assertReferences(req.body);
    const candidate = {
      ...req.body,
      academicYear: req.body.academicYear ?? '2026/2027',
      semester: req.body.semester ?? 'ganjil',
    };
    await assertNoOverlap(candidate);

    const schedule = await Schedule.create(candidate);
    await schedule.populate(['classId', 'subjectId', 'teacherId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'schedule.create',
      targetType: 'schedule',
      targetId: schedule._id,
      targetLabel: `${schedule.classId?.name ?? ''} • ${schedule.subjectId?.name ?? ''}`,
    });
    return sendSuccess(res, { schedule: schedule.toPublicJSON() }, 201);
  }),
);

router.patch(
  '/:id',
  requireAuth,
  requirePermissions(P.SCHEDULES_MANAGE),
  validate(updateScheduleSchema),
  asyncHandler(async (req, res) => {
    const schedule = await Schedule.findById(req.params.id);
    if (!schedule) throw AppError.notFound('Jadwal tidak ditemukan', 'SCHEDULE_NOT_FOUND');

    await assertReferences(req.body);

    const candidate = {
      classId: req.body.classId ?? schedule.classId,
      teacherId: req.body.teacherId ?? schedule.teacherId,
      dayOfWeek: req.body.dayOfWeek ?? schedule.dayOfWeek,
      startTime: req.body.startTime ?? schedule.startTime,
      endTime: req.body.endTime ?? schedule.endTime,
      academicYear: req.body.academicYear ?? schedule.academicYear,
      semester: req.body.semester ?? schedule.semester,
      isActive: req.body.isActive ?? schedule.isActive,
    };
    if (candidate.endTime <= candidate.startTime) {
      throw AppError.badRequest('Jam selesai harus setelah jam mulai', 'INVALID_TIME_RANGE');
    }
    // Jadwal yang dinonaktifkan tidak perlu cek bentrok; mengaktifkan kembali
    // jadwal lama tetap wajib dicek supaya tidak menimpa jadwal lain.
    if (candidate.isActive !== false) await assertNoOverlap(candidate, schedule._id);

    for (const field of Object.keys(req.body)) schedule[field] = req.body[field];
    await schedule.save();
    await schedule.populate(['classId', 'subjectId', 'teacherId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'schedule.update',
      targetType: 'schedule',
      targetId: schedule._id,
      targetLabel: `${schedule.classId?.name ?? ''} • ${schedule.subjectId?.name ?? ''}`,
      metadata: { fields: Object.keys(req.body) },
    });
    return sendSuccess(res, { schedule: schedule.toPublicJSON() });
  }),
);

router.delete(
  '/:id',
  requireAuth,
  requirePermissions(P.SCHEDULES_MANAGE),
  asyncHandler(async (req, res) => {
    const schedule = await Schedule.findById(req.params.id);
    if (!schedule) throw AppError.notFound('Jadwal tidak ditemukan', 'SCHEDULE_NOT_FOUND');

    await schedule.populate(['classId', 'subjectId']);
    await Schedule.deleteOne({ _id: schedule._id });

    await audit.record({
      actor: req.user,
      req,
      action: 'schedule.delete',
      targetType: 'schedule',
      targetId: schedule._id,
      targetLabel: `${schedule.classId?.name ?? ''} • ${schedule.subjectId?.name ?? ''}`,
    });
    return sendSuccess(res, { message: 'Jadwal dihapus' });
  }),
);

module.exports = router;
