'use strict';

const express = require('express');
const multer = require('multer');
const { z } = require('zod');

const Attendance = require('./attendance.model');
const User = require('../users/user.model');
const audit = require('../audit/audit.service');
const attendanceService = require('./attendance.service');
const deviceService = require('../devices/device.service');
const faceService = require('../faces/face.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { attendanceLimiter } = require('../../middlewares/rateLimit');
const { attendanceScopeFilter, visibleClassIds } = require('../../utils/scope');
const { PERMISSIONS: P, SCHOOL_WIDE_ROLES } = require('../../constants/permissions');

const router = express.Router();

/** Upload foto wajah (JPEG) ke memori — foto tidak pernah disimpan ke disk. */
const photoUpload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: faceService.MAX_IMAGE_BYTES, files: 1 },
  fileFilter: (req, file, callback) => {
    if (file.mimetype === 'image/jpeg') return callback(null, true);
    return callback(AppError.badRequest('Format foto harus JPEG', 'INVALID_IMAGE'));
  },
});

const { ATTENDANCE_STATUSES } = Attendance;

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid');
const dateString = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format tanggal harus YYYY-MM-DD');

const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(200).default(50),
  from: dateString.optional(),
  to: dateString.optional(),
  classId: objectId.optional(),
  userId: objectId.optional(),
  status: z.enum(ATTENDANCE_STATUSES).optional(),
});

const manualSchema = z.object({
  userId: objectId,
  date: dateString,
  status: z.enum(ATTENDANCE_STATUSES),
  note: z.string().trim().max(300).nullable().optional(),
});

const updateSchema = z.object({
  status: z.enum(ATTENDANCE_STATUSES).optional(),
  note: z.string().trim().max(300).nullable().optional(),
});

/** Guru mapel hanya boleh mengisi absensi siswa di kelas yang diajar. */
async function assertCanManageStudent(actor, student) {
  if (SCHOOL_WIDE_ROLES.includes(actor.role)) return;
  const classIds = await visibleClassIds(actor);
  if (!student.classId || !classIds.includes(String(student.classId))) {
    throw AppError.forbidden('Siswa ini bukan dari kelas yang kamu ampu', 'FORBIDDEN');
  }
}

/** Daftar absensi harian sesuai cakupan role (milik sendiri / kelas / sekolah). */
router.get(
  '/',
  requireAuth,
  validate(listQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const { page, limit } = req.query;
    const filter = { sessionId: null };
    const and = [];

    const scope = await attendanceScopeFilter(req.user);
    if (Object.keys(scope).length > 0) and.push(scope);
    if (req.query.classId) and.push({ classId: req.query.classId });
    if (req.query.userId) and.push({ userId: req.query.userId });
    if (and.length > 0) filter.$and = and;

    if (req.query.from || req.query.to) {
      filter.date = {};
      if (req.query.from) filter.date.$gte = req.query.from;
      if (req.query.to) filter.date.$lte = req.query.to;
    }
    if (req.query.status) filter.status = req.query.status;

    const [items, total] = await Promise.all([
      Attendance.find(filter)
        .populate('userId', 'name email nis')
        .populate('classId', 'name')
        .sort({ date: -1, createdAt: -1 })
        .skip((page - 1) * limit)
        .limit(limit),
      Attendance.countDocuments(filter),
    ]);

    return sendSuccess(res, {
      items: items.map((item) => item.toPublicJSON()),
      page,
      limit,
      total,
      totalPages: Math.max(1, Math.ceil(total / limit)),
    });
  }),
);

// ====================================================================== Absen kamera
const historyQuerySchema = z.object({
  from: dateString.optional(),
  to: dateString.optional(),
  limit: z.coerce.number().int().min(1).max(100).default(30),
});

/** Liveness dikirim sebagai string JSON di dalam multipart. */
function parseLiveness(value) {
  if (typeof value !== 'string' || value.trim() === '') {
    throw AppError.badRequest('Data liveness wajib dikirim', 'LIVENESS_REQUIRED');
  }
  try {
    return JSON.parse(value);
  } catch (error) {
    throw AppError.badRequest('Format data liveness tidak valid', 'LIVENESS_REQUIRED');
  }
}

/** Ringkasan absensi hari ini (status, jam buka/tutup, geofence, wajah). */
router.get(
  '/me/today',
  requireAuth,
  asyncHandler(async (req, res) => {
    const data = await attendanceService.today(req.user);
    return sendSuccess(res, data);
  }),
);

/** Riwayat absensi milik sendiri. */
router.get(
  '/me/history',
  requireAuth,
  validate(historyQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const items = await attendanceService.history(req.user._id, req.query);
    return sendSuccess(res, { items });
  }),
);

/** Absen masuk lewat kamera: wajah + liveness + geofence. */
router.post(
  '/check-in',
  requireAuth,
  requirePermissions(P.ATTENDANCE_CHECKIN),
  attendanceLimiter,
  photoUpload.single('photo'),
  asyncHandler(async (req, res) => {
    if (!req.file) throw AppError.badRequest('Foto wajah wajib diunggah', 'PHOTO_REQUIRED');

    const session = await deviceService.findActiveSession(req.sessionId, req.user._id);
    const result = await attendanceService.checkIn({
      user: req.user,
      session,
      deviceId: req.get('x-device-id'),
      photo: req.file.buffer,
      position: attendanceService.normalizePosition(req.body),
      liveness: parseLiveness(req.body.liveness),
    });
    await result.attendance.populate(['userId', 'classId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'attendance.checkin',
      targetType: 'attendance',
      targetId: result.attendance._id,
      targetLabel: `${req.user.name} • ${result.now.date}`,
      metadata: {
        status: result.attendance.status,
        method: 'face',
        distanceMeters: result.attendance.distanceMeters,
        faceDistance: result.attendance.faceDistance,
        liveness: result.attendance.livenessChallenges,
      },
    });
    return sendSuccess(res, { attendance: result.attendance.toPublicJSON() }, 201);
  }),
);

/** Absen pulang lewat kamera: wajib sudah absen masuk hari ini. */
router.post(
  '/check-out',
  requireAuth,
  requirePermissions(P.ATTENDANCE_CHECKIN),
  attendanceLimiter,
  photoUpload.single('photo'),
  asyncHandler(async (req, res) => {
    if (!req.file) throw AppError.badRequest('Foto wajah wajib diunggah', 'PHOTO_REQUIRED');

    const session = await deviceService.findActiveSession(req.sessionId, req.user._id);
    const result = await attendanceService.checkOut({
      user: req.user,
      session,
      deviceId: req.get('x-device-id'),
      photo: req.file.buffer,
      position: attendanceService.normalizePosition(req.body),
      liveness: parseLiveness(req.body.liveness),
    });
    await result.attendance.populate(['userId', 'classId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'attendance.checkout',
      targetType: 'attendance',
      targetId: result.attendance._id,
      targetLabel: `${req.user.name} • ${result.now.date}`,
      metadata: {
        method: 'face',
        distanceMeters: result.location.distanceMeters,
        faceDistance: result.attendance.faceDistance,
        liveness: result.challengeTypes,
      },
    });
    return sendSuccess(res, { attendance: result.attendance.toPublicJSON() });
  }),
);

/** Input absensi manual oleh TU/admin/guru (upsert per siswa + tanggal). */
router.post(
  '/manual',
  requireAuth,
  requirePermissions(P.ATTENDANCE_MANAGE),
  validate(manualSchema),
  asyncHandler(async (req, res) => {
    const student = await User.findById(req.body.userId);
    if (!student) throw AppError.notFound('Siswa tidak ditemukan', 'USER_NOT_FOUND');
    if (student.role !== 'siswa') {
      throw AppError.badRequest('Absensi manual hanya untuk akun siswa', 'NOT_A_STUDENT');
    }
    await assertCanManageStudent(req.user, student);

    const present = req.body.status === 'hadir' || req.body.status === 'terlambat';
    const attendance = await Attendance.findOneAndUpdate(
      { userId: student._id, date: req.body.date, sessionId: null },
      {
        $set: {
          status: req.body.status,
          note: req.body.note ?? null,
          classId: student.classId,
          method: 'manual',
          createdBy: req.user._id,
        },
        $setOnInsert: { checkInAt: present ? new Date() : null },
      },
      { new: true, upsert: true, runValidators: true, setDefaultsOnInsert: true },
    );
    await attendance.populate(['userId', 'classId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'attendance.manual',
      targetType: 'attendance',
      targetId: attendance._id,
      targetLabel: `${student.name} • ${req.body.date}`,
      metadata: { status: req.body.status },
    });
    return sendSuccess(res, { attendance: attendance.toPublicJSON() }, 201);
  }),
);

router.patch(
  '/:id',
  requireAuth,
  requirePermissions(P.ATTENDANCE_MANAGE),
  validate(updateSchema),
  asyncHandler(async (req, res) => {
    const attendance = await Attendance.findById(req.params.id);
    if (!attendance) throw AppError.notFound('Data absensi tidak ditemukan', 'ATTENDANCE_NOT_FOUND');

    const student = await User.findById(attendance.userId);
    if (student) await assertCanManageStudent(req.user, student);

    const before = attendance.status;
    if (req.body.status !== undefined) attendance.status = req.body.status;
    if (req.body.note !== undefined) attendance.note = req.body.note;
    await attendance.save();
    await attendance.populate(['userId', 'classId']);

    await audit.record({
      actor: req.user,
      req,
      action: 'attendance.update',
      targetType: 'attendance',
      targetId: attendance._id,
      targetLabel: `${attendance.userId?.name ?? ''} • ${attendance.date}`,
      metadata: { before, after: attendance.status },
    });
    return sendSuccess(res, { attendance: attendance.toPublicJSON() });
  }),
);

router.delete(
  '/:id',
  requireAuth,
  requirePermissions(P.ATTENDANCE_MANAGE),
  asyncHandler(async (req, res) => {
    const attendance = await Attendance.findById(req.params.id);
    if (!attendance) throw AppError.notFound('Data absensi tidak ditemukan', 'ATTENDANCE_NOT_FOUND');

    const student = await User.findById(attendance.userId);
    if (student) await assertCanManageStudent(req.user, student);

    await attendance.populate('userId');
    await Attendance.deleteOne({ _id: attendance._id });

    await audit.record({
      actor: req.user,
      req,
      action: 'attendance.delete',
      targetType: 'attendance',
      targetId: attendance._id,
      targetLabel: `${attendance.userId?.name ?? ''} • ${attendance.date}`,
    });
    return sendSuccess(res, { message: 'Data absensi dihapus' });
  }),
);

module.exports = router;
