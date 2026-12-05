'use strict';

const userService = require('./user.service');
const userImporter = require('./user.importer');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const AppError = require('../../utils/AppError');

const XLSX_MIME = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

function sendFile(res, buffer, filename, contentType) {
  res.setHeader('Content-Type', contentType);
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  res.setHeader('Content-Length', buffer.length);
  return res.status(200).send(buffer);
}

function todayStamp() {
  return new Date().toISOString().slice(0, 10).replace(/-/g, '');
}

// ---------------------------------------------------------------- Profil sendiri

const updateMe = asyncHandler(async (req, res) => {
  const user = await userService.updateOwnProfile(req.user, req.body, req);
  return sendSuccess(res, { user: user.toPublicJSON() });
});

const changeMyPassword = asyncHandler(async (req, res) => {
  const result = await userService.changeOwnPassword(
    req.user,
    req.body,
    req.sessionId,
    req,
  );
  return sendSuccess(res, {
    message: 'Kata sandi berhasil diubah',
    revokedSessions: result.revokedSessions,
  });
});

// ---------------------------------------------------------------- Admin

const list = asyncHandler(async (req, res) => {
  const result = await userService.listUsers(req.user, req.query);
  return sendSuccess(res, result);
});

const detail = asyncHandler(async (req, res) => {
  const user = await userService.getUserById(req.user, req.params.id);
  return sendSuccess(res, { user: user.toPublicJSON() });
});

const update = asyncHandler(async (req, res) => {
  const user = await userService.updateUser(req.user, req.params.id, req.body, req);
  return sendSuccess(res, { user: user.toPublicJSON() });
});

const changeStatus = asyncHandler(async (req, res) => {
  const user = await userService.changeStatus(
    req.user,
    req.params.id,
    req.body,
    req,
  );
  return sendSuccess(res, { user: user.toPublicJSON() });
});

const remove = asyncHandler(async (req, res) => {
  const user = await userService.deleteUser(req.user, req.params.id, req);
  return sendSuccess(res, { message: 'Pengguna dihapus', id: user._id.toString() });
});

const stats = asyncHandler(async (req, res) => {
  const data = await userService.accountStats();
  return sendSuccess(res, data);
});

// ---------------------------------------------------------------- Excel

const exportExcel = asyncHandler(async (req, res) => {
  const buffer = await userImporter.exportUsers(req.user, req.query);
  return sendFile(res, buffer, `pengguna-${todayStamp()}.xlsx`, XLSX_MIME);
});

const importTemplate = asyncHandler(async (req, res) => {
  const buffer = await userImporter.buildTemplate();
  return sendFile(res, buffer, 'template-impor-pengguna.xlsx', XLSX_MIME);
});

const importExcel = asyncHandler(async (req, res) => {
  if (!req.file || !req.file.buffer) {
    throw AppError.badRequest('File Excel wajib diunggah pada field "file"', 'FILE_REQUIRED');
  }
  const summary = await userImporter.importUsers(req.user, req.file.buffer, req);
  return sendSuccess(res, summary);
});

module.exports = {
  updateMe,
  changeMyPassword,
  list,
  detail,
  update,
  changeStatus,
  remove,
  stats,
  exportExcel,
  importTemplate,
  importExcel,
};
