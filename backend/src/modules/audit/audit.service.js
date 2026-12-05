'use strict';

const AuditLog = require('./audit.model');
const logger = require('../../config/logger');

/**
 * Menyimpan satu entri audit log. Tidak pernah melempar error supaya
 * kegagalan pencatatan tidak membatalkan aksi utama.
 */
async function record({
  actor = null,
  action,
  targetType = null,
  targetId = null,
  targetLabel = null,
  metadata = {},
  req = null,
}) {
  try {
    await AuditLog.create({
      actorId: actor?._id ?? null,
      actorName: actor?.name ?? 'Sistem',
      actorRole: actor?.role ?? null,
      action,
      targetType,
      targetId,
      targetLabel,
      metadata,
      ipAddress: req?.ip ?? null,
      userAgent: req?.get?.('user-agent') ?? null,
    });
  } catch (error) {
    logger.error(`Gagal menyimpan audit log (${action}):`, error.message);
  }
}

/** Daftar audit log dengan filter & paginasi. */
async function list({ page = 1, limit = 25, actorId, action, targetType, from, to }) {
  const filter = {};
  if (actorId) filter.actorId = actorId;
  if (action) filter.action = action;
  if (targetType) filter.targetType = targetType;
  if (from || to) {
    filter.createdAt = {};
    if (from) filter.createdAt.$gte = new Date(`${from}T00:00:00.000Z`);
    if (to) filter.createdAt.$lte = new Date(`${to}T23:59:59.999Z`);
  }

  const [items, total] = await Promise.all([
    AuditLog.find(filter)
      .sort({ createdAt: -1 })
      .skip((page - 1) * limit)
      .limit(limit),
    AuditLog.countDocuments(filter),
  ]);

  return {
    items: items.map((item) => item.toPublicJSON()),
    page,
    limit,
    total,
    totalPages: Math.max(1, Math.ceil(total / limit)),
  };
}

/** Daftar action unik — untuk mengisi dropdown filter di UI. */
async function listActions() {
  return AuditLog.distinct('action');
}

module.exports = { record, list, listActions };
