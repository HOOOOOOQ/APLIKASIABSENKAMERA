'use strict';

const Class = require('./class.model');
const User = require('../users/user.model');
const AppError = require('../../utils/AppError');
const { visibleClassIds } = require('../../utils/scope');
const { TEACHER_ROLES } = require('../../constants/roles');

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** Daftar kelas untuk tabel admin (termasuk kelas nonaktif + jumlah siswa). */
async function listClasses({ includeInactive = false, search } = {}) {
  const filter = {};
  if (!includeInactive) filter.isActive = true;
  if (search) filter.name = new RegExp(escapeRegExp(search), 'i');

  const [classes, counts] = await Promise.all([
    Class.find(filter).populate('waliKelasId', 'name email').sort({ name: 1 }),
    User.aggregate([
      { $match: { role: 'siswa', status: 'active', classId: { $ne: null } } },
      { $group: { _id: '$classId', count: { $sum: 1 } } },
    ]),
  ]);

  const countByClass = new Map(counts.map((row) => [String(row._id), row.count]));
  return classes.map((item) =>
    item.toPublicJSON({ studentCount: countByClass.get(item._id.toString()) ?? 0 }),
  );
}

async function assertWaliKelas(waliKelasId) {
  if (!waliKelasId) return;
  const wali = await User.findById(waliKelasId);
  if (!wali) throw AppError.notFound('Wali kelas tidak ditemukan', 'USER_NOT_FOUND');
  if (!TEACHER_ROLES.includes(wali.role)) {
    throw AppError.badRequest('Wali kelas harus berstatus guru', 'INVALID_WALI_KELAS');
  }
}

async function createClass(payload, req, audit) {
  const exists = await Class.findOne({ name: payload.name });
  if (exists) throw AppError.conflict('Nama kelas sudah digunakan', 'CLASS_TAKEN');
  await assertWaliKelas(payload.waliKelasId);

  const schoolClass = await Class.create({
    name: payload.name,
    level: payload.level ?? null,
    major: payload.major ?? null,
    academicYear: payload.academicYear ?? null,
    waliKelasId: payload.waliKelasId ?? null,
    capacity: payload.capacity ?? 36,
  });
  await schoolClass.populate('waliKelasId', 'name email');

  await audit.record({
    actor: req.user,
    req,
    action: 'class.create',
    targetType: 'class',
    targetId: schoolClass._id,
    targetLabel: schoolClass.name,
  });
  return schoolClass;
}

async function updateClass(id, payload, req, audit) {
  const schoolClass = await Class.findById(id);
  if (!schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');

  if (payload.name && payload.name !== schoolClass.name) {
    const exists = await Class.findOne({ name: payload.name, _id: { $ne: id } });
    if (exists) throw AppError.conflict('Nama kelas sudah digunakan', 'CLASS_TAKEN');
  }
  if (payload.waliKelasId !== undefined) await assertWaliKelas(payload.waliKelasId);

  for (const field of ['name', 'level', 'major', 'academicYear', 'waliKelasId', 'capacity', 'isActive']) {
    if (payload[field] !== undefined) schoolClass[field] = payload[field];
  }
  await schoolClass.save();
  await schoolClass.populate('waliKelasId', 'name email');

  await audit.record({
    actor: req.user,
    req,
    action: 'class.update',
    targetType: 'class',
    targetId: schoolClass._id,
    targetLabel: schoolClass.name,
    metadata: { fields: Object.keys(payload) },
  });
  return schoolClass;
}

/**
 * Menghapus kelas. Bila masih ada siswa, kelas hanya dinonaktifkan supaya
 * data absensi lama tetap konsisten.
 */
async function deleteClass(id, req, audit) {
  const schoolClass = await Class.findById(id);
  if (!schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');

  const studentCount = await User.countDocuments({ classId: id, role: 'siswa' });
  let mode = 'deleted';
  if (studentCount > 0) {
    schoolClass.isActive = false;
    await schoolClass.save();
    mode = 'deactivated';
  } else {
    await Class.deleteOne({ _id: id });
  }

  await audit.record({
    actor: req.user,
    req,
    action: 'class.delete',
    targetType: 'class',
    targetId: schoolClass._id,
    targetLabel: schoolClass.name,
    metadata: { mode, studentCount },
  });
  return { mode, studentCount };
}

/** Daftar siswa sebuah kelas — dibatasi sesuai cakupan role pemanggil. */
async function listStudents(actor, classId) {
  const schoolClass = await Class.findById(classId);
  if (!schoolClass) throw AppError.notFound('Kelas tidak ditemukan', 'CLASS_NOT_FOUND');

  const visible = await visibleClassIds(actor);
  if (visible !== null && !visible.includes(String(classId))) {
    throw AppError.forbidden('Kamu tidak punya akses ke kelas ini', 'FORBIDDEN');
  }

  const students = await User.find({ classId, role: 'siswa' })
    .select('_id name email nis status')
    .sort({ name: 1 });

  return {
    class: schoolClass.toPublicJSON(),
    students: students.map((student) => ({
      id: student._id.toString(),
      name: student.name,
      email: student.email,
      nis: student.nis,
      status: student.status,
    })),
  };
}

module.exports = {
  listClasses,
  createClass,
  updateClass,
  deleteClass,
  listStudents,
};
