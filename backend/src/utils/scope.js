'use strict';

const Schedule = require('../modules/schedules/schedule.model');
const User = require('../modules/users/user.model');
const { SCHOOL_WIDE_ROLES } = require('../constants/permissions');

/**
 * Membatasi data yang boleh dilihat user berdasarkan role.
 *   - role tingkat sekolah  → semua data
 *   - wali/ketua kelas      → kelas sendiri
 *   - guru mapel            → kelas yang diajar (dari jadwal)
 *   - orang tua             → anak (berdasarkan NIS)
 *   - siswa                 → dirinya sendiri
 */

/** Anak yang dipantau orang tua (berdasarkan NIS). */
async function childOf(user) {
  if (!user.childNis) return null;
  return User.findOne({ nis: user.childNis }).select('_id name nis classId');
}

/** Daftar classId yang boleh dilihat; `null` berarti semua kelas. */
async function visibleClassIds(user) {
  if (SCHOOL_WIDE_ROLES.includes(user.role)) return null;

  const ids = new Set();
  if (user.classId) ids.add(String(user.classId));
  if (user.role === 'guru_mapel') {
    const taught = await Schedule.distinct('classId', {
      teacherId: user._id,
      isActive: true,
    });
    taught.forEach((id) => ids.add(String(id)));
  }
  if (user.role === 'orang_tua') {
    const child = await childOf(user);
    if (child?.classId) ids.add(String(child.classId));
  }
  return [...ids];
}

/** Filter MongoDB untuk koleksi users (termasuk dirinya sendiri). */
async function userScopeFilter(user) {
  if (SCHOOL_WIDE_ROLES.includes(user.role)) return {};

  if (user.role === 'wali_kelas' || user.role === 'ketua_kelas') {
    return user.classId
      ? { $or: [{ classId: user.classId }, { _id: user._id }] }
      : { _id: user._id };
  }

  if (user.role === 'guru_mapel') {
    const classIds = await visibleClassIds(user);
    return classIds.length
      ? { $or: [{ classId: { $in: classIds } }, { _id: user._id }] }
      : { _id: user._id };
  }

  if (user.role === 'orang_tua') {
    const child = await childOf(user);
    return child ? { $or: [{ _id: child._id }, { _id: user._id }] } : { _id: user._id };
  }

  return { _id: user._id };
}

/** Filter MongoDB untuk koleksi users — hanya siswa yang boleh dikelola/dilihat. */
async function studentScopeFilter(user) {
  if (SCHOOL_WIDE_ROLES.includes(user.role)) return { role: 'siswa' };

  if (user.role === 'orang_tua') {
    const child = await childOf(user);
    return child ? { _id: child._id } : { _id: user._id };
  }

  const classIds = await visibleClassIds(user);
  return classIds.length
    ? { role: 'siswa', classId: { $in: classIds } }
    : { _id: user._id };
}

/** Filter MongoDB untuk koleksi attendances sesuai cakupan user. */
async function attendanceScopeFilter(user) {
  if (SCHOOL_WIDE_ROLES.includes(user.role)) return {};

  if (user.role === 'orang_tua') {
    const child = await childOf(user);
    return { userId: child ? child._id : user._id };
  }
  if (user.role === 'siswa') return { userId: user._id };

  const classIds = await visibleClassIds(user);
  return classIds.length ? { classId: { $in: classIds } } : { userId: user._id };
}

module.exports = {
  childOf,
  visibleClassIds,
  userScopeFilter,
  studentScopeFilter,
  attendanceScopeFilter,
};
