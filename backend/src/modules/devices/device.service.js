'use strict';

const Device = require('./device.model');
const AppError = require('../../utils/AppError');
const { refreshTokenExpiryDate } = require('../../utils/jwt');
const { parseDeviceName, detectPlatform } = require('../../utils/userAgent');

/** Membuat sesi perangkat baru dan mengembalikan refresh token hash. */
async function createSession({ userId, sessionId, refreshTokenHash, meta }) {
  const userAgent = meta?.userAgent || '';
  return Device.create({
    _id: sessionId,
    userId,
    refreshTokenHash,
    deviceName: parseDeviceName(userAgent),
    platform: detectPlatform(userAgent),
    deviceId: meta?.deviceId || null,
    ipAddress: meta?.ip || null,
    userAgent: userAgent || null,
    lastActiveAt: new Date(),
    expiresAt: refreshTokenExpiryDate(),
  });
}

async function findActiveSession(sessionId, userId) {
  if (!sessionId) return null;
  return Device.findOne({ _id: sessionId, userId, isActive: true });
}

async function revokeSession(sessionId, userId) {
  const session = await Device.findOne({ _id: sessionId, userId });
  if (!session) throw AppError.notFound('Sesi tidak ditemukan', 'SESSION_NOT_FOUND');
  session.isActive = false;
  session.revokedAt = new Date();
  await session.save();
  return session;
}

async function revokeAllSessions(userId) {
  const result = await Device.updateMany(
    { userId, isActive: true },
    { $set: { isActive: false, revokedAt: new Date() } },
  );
  return result.modifiedCount;
}

/** Mencabut semua sesi kecuali sesi yang sedang dipakai. */
async function revokeOtherSessions(userId, keepSessionId) {
  const filter = { userId, isActive: true };
  if (keepSessionId) filter._id = { $ne: keepSessionId };
  const result = await Device.updateMany(filter, {
    $set: { isActive: false, revokedAt: new Date() },
  });
  return result.modifiedCount;
}

async function listActiveSessions(userId, currentSessionId) {
  const sessions = await Device.find({ userId, isActive: true }).sort({ lastActiveAt: -1 });
  return sessions.map((session) => session.toPublicJSON(currentSessionId));
}

module.exports = {
  createSession,
  findActiveSession,
  revokeSession,
  revokeAllSessions,
  revokeOtherSessions,
  listActiveSessions,
};
