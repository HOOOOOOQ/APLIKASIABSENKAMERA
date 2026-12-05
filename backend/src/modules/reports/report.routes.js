'use strict';

const express = require('express');
const { z } = require('zod');

const reportService = require('./report.service');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { requireAnyPermission } = require('../../middlewares/rbac');
const { validate } = require('../../middlewares/validate');
const { PERMISSIONS: P, SCHOOL_LEVEL_ADMIN_PERMISSIONS } = require('../../constants/permissions');

const router = express.Router();

const XLSX_MIME = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

const dateString = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format tanggal harus YYYY-MM-DD');

const reportQuerySchema = z.object({
  from: dateString.optional(),
  to: dateString.optional(),
  classId: z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid').optional(),
  format: z.enum(['xlsx', 'pdf']).default('xlsx'),
});

function stamp() {
  return new Date().toISOString().slice(0, 10).replace(/-/g, '');
}

function sendFile(res, buffer, filename, contentType) {
  res.setHeader('Content-Type', contentType);
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  res.setHeader('Content-Length', buffer.length);
  return res.status(200).send(buffer);
}

/** Rekap absensi (JSON) — untuk tabel & grafik di aplikasi. */
router.get(
  '/attendance',
  requireAuth,
  requireAnyPermission(P.REPORTS_ALL, P.REPORTS_CLASS),
  validate(reportQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const report = await reportService.attendanceReport(req.user, req.query);
    return sendSuccess(res, report);
  }),
);

/** Unduh rekap absensi sebagai Excel atau PDF. */
router.get(
  '/attendance/export',
  requireAuth,
  requireAnyPermission(P.REPORTS_EXPORT),
  validate(reportQuerySchema, 'query'),
  asyncHandler(async (req, res) => {
    const { format, ...query } = req.query;
    const buffer =
      format === 'pdf'
        ? await reportService.attendancePdf(req.user, query)
        : await reportService.attendanceXlsx(req.user, query);

    await audit.record({
      actor: req.user,
      req,
      action: 'report.export',
      targetType: 'report',
      targetLabel: `absensi ${query.from ?? ''} s/d ${query.to ?? ''}`,
      metadata: { format },
    });

    return format === 'pdf'
      ? sendFile(res, buffer, `laporan-absensi-${stamp()}.pdf`, 'application/pdf')
      : sendFile(res, buffer, `laporan-absensi-${stamp()}.xlsx`, XLSX_MIME);
  }),
);

/** Ringkasan dashboard admin (khusus role tingkat sekolah). */
router.get(
  '/dashboard',
  requireAuth,
  requireAnyPermission(...SCHOOL_LEVEL_ADMIN_PERMISSIONS),
  asyncHandler(async (req, res) => {
    const data = await reportService.dashboard();
    return sendSuccess(res, data);
  }),
);

router.use((req, res, next) => next(AppError.notFound('Endpoint laporan tidak ditemukan')));
module.exports = router;
