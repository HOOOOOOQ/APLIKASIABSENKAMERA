'use strict';

const express = require('express');
const { z } = require('zod');

const Setting = require('./setting.model');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requirePermissions } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { PERMISSIONS: P } = require('../../constants/permissions');

const router = express.Router();

const timeString = z
  .string()
  .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Format jam harus HH:mm');

const updateSettingSchema = z.object({
  schoolName: z.string().trim().min(3).max(120).optional(),
  npsn: z.string().trim().max(20).nullable().optional(),
  address: z.string().trim().max(300).nullable().optional(),
  academicYear: z.string().trim().max(20).optional(),
  semester: z.enum(['ganjil', 'genap']).optional(),
  geofence: z
    .object({
      latitude: z.coerce.number().min(-90).max(90),
      longitude: z.coerce.number().min(-180).max(180),
      radiusMeters: z.coerce.number().min(10).max(5000),
    })
    .optional(),
  attendance: z
    .object({
      checkInStart: timeString,
      checkInEnd: timeString,
      lateAfter: timeString,
      checkOutStart: timeString,
      checkOutEnd: timeString,
    })
    .optional(),
});

/** Ambil pengaturan (dibuat default bila belum ada). */
async function getOrCreate() {
  let settings = await Setting.findOne({ key: 'school' });
  if (!settings) settings = await Setting.create({ key: 'school' });
  return settings;
}

router.get(
  '/',
  requireAuth,
  asyncHandler(async (req, res) => {
    const settings = await getOrCreate();
    return sendSuccess(res, { settings: settings.toPublicJSON() });
  }),
);

router.put(
  '/',
  requireAuth,
  requirePermissions(P.SETTINGS_MANAGE),
  validate(updateSettingSchema),
  asyncHandler(async (req, res) => {
    const settings = await getOrCreate();
    const body = req.body;

    for (const field of ['schoolName', 'npsn', 'address', 'academicYear', 'semester']) {
      if (body[field] !== undefined) settings[field] = body[field];
    }
    if (body.geofence) settings.geofence = { ...settings.geofence?.toObject?.(), ...body.geofence };
    if (body.attendance) {
      settings.attendance = { ...settings.attendance?.toObject?.(), ...body.attendance };
    }
    settings.updatedBy = req.user._id;
    await settings.save();

    await audit.record({
      actor: req.user,
      req,
      action: 'settings.update',
      targetType: 'setting',
      targetLabel: settings.schoolName,
      metadata: { fields: Object.keys(body) },
    });
    return sendSuccess(res, { settings: settings.toPublicJSON() });
  }),
);

router.use((req, res, next) => next(AppError.notFound('Endpoint pengaturan tidak ditemukan')));
module.exports = router;
