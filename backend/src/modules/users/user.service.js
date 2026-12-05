'use strict';

const User = require('./user.model');
const Class = require('../classes/class.model');
const AppError = require('../../utils/AppError');

/**
 * Menyimpan data onboarding. Akun tetap berstatus `pending` sampai admin
 * memverifikasi (Fase 2: halaman approval admin).
 */
async function submitOnboarding(user, payload) {
  if (user.status === 'active') {
    throw AppError.badRequest('Akun sudah aktif', 'ALREADY_ACTIVE');
  }

  if (payload.nis) {
    const taken = await User.findOne({ nis: payload.nis, _id: { $ne: user._id } });
    if (taken) throw AppError.conflict('NIS sudah digunakan akun lain', 'NIS_TAKEN');
  }
  if (payload.nip) {
    const taken = await User.findOne({ nip: payload.nip, _id: { $ne: user._id } });
    if (taken) throw AppError.conflict('NIP sudah digunakan akun lain', 'NIP_TAKEN');
  }
  if (payload.classId) {
    const schoolClass = await Class.findById(payload.classId);
    if (!schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');
  }

  user.requestedRole = payload.requestedRole;
  user.nis = payload.nis;
  user.nip = payload.nip;
  user.classId = payload.classId;
  user.childNis = payload.childNis;
  user.profile = { ...user.profile?.toObject?.(), phone: payload.phone };
  user.needsOnboarding = false;
  user.status = 'pending';
  user.rejectionReason = null;
  await user.save();

  // Muat data kelas agar respons menyertakan nama kelas.
  await user.populate('classId');
  return user;
}

module.exports = { submitOnboarding };
