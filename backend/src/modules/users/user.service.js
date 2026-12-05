'use strict';

const bcrypt = require('bcryptjs');

const User = require('./user.model');
const Class = require('../classes/class.model');
const deviceService = require('../devices/device.service');
const audit = require('../audit/audit.service');
const AppError = require('../../utils/AppError');
const { userScopeFilter } = require('../../utils/scope');

const BCRYPT_ROUNDS = 12;

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/**
 * Menyimpan data onboarding. Akun tetap berstatus `pending` sampai admin
 * memverifikasi.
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

// ---------------------------------------------------------------- Admin

/** Membangun filter MongoDB dari query + cakupan role aktor. */
async function buildUserFilter(actor, { role, status, classId, search } = {}) {
  const filter = {};
  const and = [];

  const scope = await userScopeFilter(actor);
  if (scope.$or) and.push({ $or: scope.$or });
  else Object.assign(filter, scope);

  if (role) filter.role = role;
  if (status) filter.status = status;
  if (classId) filter.classId = classId;
  if (search) {
    const rx = new RegExp(escapeRegExp(search), 'i');
    and.push({ $or: [{ name: rx }, { email: rx }, { nis: rx }, { nip: rx }] });
  }
  if (and.length > 0) filter.$and = and;

  return filter;
}

async function listUsers(actor, query) {
  const { page, limit, sort } = query;
  const filter = await buildUserFilter(actor, query);

  const [users, total] = await Promise.all([
    User.find(filter)
      .populate('classId', 'name')
      .sort(sort)
      .skip((page - 1) * limit)
      .limit(limit),
    User.countDocuments(filter),
  ]);

  return {
    items: users.map((user) => user.toPublicJSON()),
    page,
    limit,
    total,
    totalPages: Math.max(1, Math.ceil(total / limit)),
  };
}

async function getUserById(actor, id) {
  const scope = await userScopeFilter(actor);
  const user = await User.findOne({ $and: [{ _id: id }, scope] }).populate('classId', 'name');
  if (!user) throw AppError.notFound('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  return user;
}

function assertCanManage(actor, target) {
  if (String(actor._id) === String(target._id)) {
    throw AppError.badRequest('Tidak bisa mengubah akun sendiri', 'SELF_ACTION');
  }
  if (target.role === 'super_admin' && actor.role !== 'super_admin') {
    throw AppError.forbidden('Hanya super admin yang boleh mengelola super admin', 'FORBIDDEN');
  }
}

async function assertUniqueIdentity(userId, { nis, nip }) {
  if (nis) {
    const taken = await User.findOne({ nis, _id: { $ne: userId } });
    if (taken) throw AppError.conflict('NIS sudah digunakan akun lain', 'NIS_TAKEN');
  }
  if (nip) {
    const taken = await User.findOne({ nip, _id: { $ne: userId } });
    if (taken) throw AppError.conflict('NIP sudah digunakan akun lain', 'NIP_TAKEN');
  }
}

async function assertClassExists(classId) {
  if (!classId) return;
  const schoolClass = await Class.findById(classId);
  if (!schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');
}

/** Approve / reject / suspend / activate akun. */
async function changeStatus(actor, id, payload, req) {
  const user = await User.findById(id);
  if (!user) throw AppError.notFound('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  assertCanManage(actor, user);

  const before = { status: user.status, role: user.role };
  const { action } = payload;

  if (action === 'approve') {
    const role = payload.role || user.requestedRole || user.role;
    if (role === 'super_admin' && actor.role !== 'super_admin') {
      throw AppError.forbidden('Hanya super admin yang boleh menetapkan role super admin', 'FORBIDDEN');
    }
    await assertClassExists(payload.classId);
    user.role = role;
    user.status = 'active';
    user.rejectionReason = null;
    user.needsOnboarding = false;
    if (payload.classId !== undefined) user.classId = payload.classId;
    if (payload.title !== undefined) user.title = payload.title;
  } else if (action === 'reject') {
    user.status = 'rejected';
    user.rejectionReason = payload.reason;
  } else if (action === 'suspend') {
    user.status = 'suspended';
    user.rejectionReason = payload.reason;
  } else {
    user.status = 'active';
    user.rejectionReason = null;
  }

  await user.save();
  if (action === 'reject' || action === 'suspend') {
    await deviceService.revokeAllSessions(user._id);
  }

  await audit.record({
    actor,
    req,
    action: `user.${action}`,
    targetType: 'user',
    targetId: user._id,
    targetLabel: user.email,
    metadata: { before, after: { status: user.status, role: user.role }, reason: payload.reason },
  });

  await user.populate('classId', 'name');
  return user;
}

/** Admin mengubah data akun. */
async function updateUser(actor, id, payload, req) {
  const user = await User.findById(id);
  if (!user) throw AppError.notFound('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  assertCanManage(actor, user);

  if (payload.role === 'super_admin' && actor.role !== 'super_admin') {
    throw AppError.forbidden('Hanya super admin yang boleh menetapkan role super admin', 'FORBIDDEN');
  }
  await assertUniqueIdentity(user._id, payload);
  await assertClassExists(payload.classId);

  const before = {
    name: user.name,
    role: user.role,
    classId: user.classId ? String(user.classId) : null,
    title: user.title,
    nis: user.nis,
    nip: user.nip,
  };

  for (const field of ['name', 'role', 'classId', 'title', 'nis', 'nip']) {
    if (payload[field] !== undefined) user[field] = payload[field];
  }
  await user.save();

  await audit.record({
    actor,
    req,
    action: 'user.update',
    targetType: 'user',
    targetId: user._id,
    targetLabel: user.email,
    metadata: {
      before,
      after: {
        name: user.name,
        role: user.role,
        classId: user.classId ? String(user.classId) : null,
        title: user.title,
        nis: user.nis,
        nip: user.nip,
      },
    },
  });

  await user.populate('classId', 'name');
  return user;
}

async function deleteUser(actor, id, req) {
  const user = await User.findById(id);
  if (!user) throw AppError.notFound('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  assertCanManage(actor, user);

  await deviceService.revokeAllSessions(user._id);
  await User.deleteOne({ _id: user._id });

  await audit.record({
    actor,
    req,
    action: 'user.delete',
    targetType: 'user',
    targetId: user._id,
    targetLabel: user.email,
    metadata: { role: user.role, status: user.status },
  });

  return user;
}

// ---------------------------------------------------------------- Profil sendiri

async function updateOwnProfile(user, payload, req) {
  const profile = { ...(user.profile?.toObject?.() ?? {}) };
  if (payload.phone !== undefined) profile.phone = payload.phone;
  if (payload.bio !== undefined) profile.bio = payload.bio;
  if (payload.address !== undefined) profile.address = payload.address;
  if (payload.birthDate !== undefined) {
    profile.birthDate = payload.birthDate ? new Date(`${payload.birthDate}T00:00:00.000Z`) : null;
  }

  if (payload.name !== undefined) user.name = payload.name;
  if (payload.avatarUrl !== undefined) user.avatarUrl = payload.avatarUrl;
  user.profile = profile;
  await user.save();

  await audit.record({
    actor: user,
    req,
    action: 'profile.update',
    targetType: 'user',
    targetId: user._id,
    targetLabel: user.email,
    metadata: { fields: Object.keys(payload) },
  });

  await user.populate('classId', 'name');
  return user;
}

async function changeOwnPassword(user, payload, sessionId, req) {
  const fresh = await User.findById(user._id).select('+passwordHash');
  if (!fresh) throw AppError.notFound('Pengguna tidak ditemukan', 'USER_NOT_FOUND');

  if (fresh.passwordHash) {
    const valid = await bcrypt.compare(payload.currentPassword, fresh.passwordHash);
    if (!valid) {
      throw AppError.badRequest('Kata sandi saat ini salah', 'INVALID_CURRENT_PASSWORD');
    }
    if (payload.currentPassword === payload.newPassword) {
      throw AppError.badRequest('Kata sandi baru harus berbeda dari yang lama', 'PASSWORD_UNCHANGED');
    }
  }

  fresh.passwordHash = await bcrypt.hash(payload.newPassword, BCRYPT_ROUNDS);
  await fresh.save();

  // Perangkat lain harus login ulang; sesi saat ini tetap aktif.
  const revoked = await deviceService.revokeOtherSessions(fresh._id, sessionId);

  await audit.record({
    actor: user,
    req,
    action: 'profile.password_change',
    targetType: 'user',
    targetId: user._id,
    targetLabel: user.email,
    metadata: { revokedSessions: revoked },
  });

  return { revokedSessions: revoked };
}

// ---------------------------------------------------------------- Statistik

/** Ringkasan jumlah akun per status & role (untuk dashboard admin). */
async function accountStats() {
  const [byStatus, byRole, total] = await Promise.all([
    User.aggregate([{ $group: { _id: '$status', count: { $sum: 1 } } }]),
    User.aggregate([{ $group: { _id: '$role', count: { $sum: 1 } } }]),
    User.countDocuments(),
  ]);

  return {
    total,
    byStatus: Object.fromEntries(byStatus.map((row) => [row._id, row.count])),
    byRole: Object.fromEntries(byRole.map((row) => [row._id, row.count])),
  };
}

module.exports = {
  submitOnboarding,
  buildUserFilter,
  listUsers,
  getUserById,
  changeStatus,
  updateUser,
  deleteUser,
  updateOwnProfile,
  changeOwnPassword,
  accountStats,
};
