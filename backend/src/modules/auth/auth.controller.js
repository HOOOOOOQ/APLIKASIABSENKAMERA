'use strict';

const authService = require('./auth.service');
const deviceService = require('../devices/device.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');

/** Metadata perangkat dari request (User-Agent + IP + device ID aplikasi). */
function requestMeta(req) {
  return {
    userAgent: req.get('user-agent') || '',
    ip: req.ip,
    deviceId: req.get('x-device-id') || null,
  };
}

const register = asyncHandler(async (req, res) => {
  const result = await authService.register({ ...req.body, meta: requestMeta(req) });
  return sendSuccess(res, result, 201);
});

const login = asyncHandler(async (req, res) => {
  const result = await authService.loginWithEmail({ ...req.body, meta: requestMeta(req) });
  return sendSuccess(res, result);
});

const google = asyncHandler(async (req, res) => {
  const result = await authService.loginWithGoogle({ ...req.body, meta: requestMeta(req) });
  return sendSuccess(res, result);
});

const refresh = asyncHandler(async (req, res) => {
  const tokens = await authService.refreshSession({
    refreshToken: req.body.refreshToken,
    meta: requestMeta(req),
  });
  return sendSuccess(res, { tokens });
});

const logout = asyncHandler(async (req, res) => {
  await authService.logout({
    userId: req.user._id,
    sessionId: req.sessionId,
    refreshToken: req.body?.refreshToken,
  });
  return sendSuccess(res, { message: 'Berhasil keluar' });
});

const logoutAll = asyncHandler(async (req, res) => {
  const revoked = await authService.logoutAll({ userId: req.user._id });
  return sendSuccess(res, { message: 'Semua sesi dihentikan', revoked });
});

const me = asyncHandler(async (req, res) => {
  await req.user.populate('classId', 'name');
  return sendSuccess(res, { user: req.user.toPublicJSON() });
});

const sessions = asyncHandler(async (req, res) => {
  const list = await deviceService.listActiveSessions(req.user._id, req.sessionId);
  return sendSuccess(res, { sessions: list });
});

const revokeSession = asyncHandler(async (req, res) => {
  await deviceService.revokeSession(req.params.id, req.user._id);
  return sendSuccess(res, { message: 'Sesi dicabut' });
});

const forgotPassword = asyncHandler(async (req, res) => {
  const { debugOtp } = await authService.requestPasswordOtp({ email: req.body.email });
  return sendSuccess(res, {
    message: 'Jika email terdaftar, kode OTP telah dikirim',
    ...(debugOtp ? { debugOtp } : {}),
  });
});

const verifyOtp = asyncHandler(async (req, res) => {
  const { resetToken } = await authService.verifyPasswordOtp(req.body);
  return sendSuccess(res, { resetToken });
});

const resetPassword = asyncHandler(async (req, res) => {
  await authService.resetPassword(req.body);
  return sendSuccess(res, { message: 'Kata sandi berhasil diubah' });
});

module.exports = {
  register,
  login,
  google,
  refresh,
  logout,
  logoutAll,
  me,
  sessions,
  revokeSession,
  forgotPassword,
  verifyOtp,
  resetPassword,
};
