'use strict';

const ExcelJS = require('exceljs');

const Attendance = require('../attendances/attendance.model');
const User = require('../users/user.model');
const Class = require('../classes/class.model');
const Subject = require('../subjects/subject.model');
const AuditLog = require('../audit/audit.model');
const userService = require('../users/user.service');
const roleService = require('../roles/role.service');
const logger = require('../../config/logger');
const AppError = require('../../utils/AppError');
const { visibleClassIds } = require('../../utils/scope');
const { buildTablePdf } = require('../../utils/pdf');
const { PERMISSIONS: P } = require('../../constants/permissions');

const STATUSES = ['hadir', 'terlambat', 'izin', 'sakit', 'alpa'];
const STATUS_LABELS = {
  hadir: 'Hadir',
  terlambat: 'Terlambat',
  izin: 'Izin',
  sakit: 'Sakit',
  alpa: 'Alpa',
};
const MAX_STUDENTS = 2000;

function isoDate(date) {
  return date.toISOString().slice(0, 10);
}

function defaultRange() {
  const to = new Date();
  const from = new Date(to);
  from.setDate(from.getDate() - 6);
  return { from: isoDate(from), to: isoDate(to) };
}

function percentage(part, total) {
  if (!total) return 0;
  return Math.round((part / total) * 1000) / 10;
}

function emptyCounts() {
  return { hadir: 0, terlambat: 0, izin: 0, sakit: 0, alpa: 0 };
}

function countsFromGroup(row) {
  const counts = emptyCounts();
  for (const status of STATUSES) counts[status] = row[status] ?? 0;
  return counts;
}

function totalOf(counts) {
  return STATUSES.reduce((sum, status) => sum + counts[status], 0);
}

/** Menentukan kelas yang boleh dilaporkan (seluruh sekolah atau kelas sendiri). */
async function resolveScope(actor, requestedClassId) {
  let permissions;
  try {
    // strict: kegagalan membaca matriks role tidak boleh diganti matriks
    // konstanta, karena matriks konstanta bisa lebih longgar daripada yang
    // sudah ditetapkan admin.
    permissions = await roleService.getPermissions(actor.role, { strict: true });
  } catch (error) {
    // Fail closed: tanpa daftar permission yang sah, akses ditolak.
    logger.warn(
      `Akses laporan ditolak karena permission role gagal dimuat (${actor.role}): ${error.message}`,
    );
    throw AppError.forbidden('Kamu tidak punya akses ke laporan', 'FORBIDDEN');
  }

  const granted = Array.isArray(permissions) ? permissions : [];
  const has = (permission) => granted.includes('*') || granted.includes(permission);
  const canAll = has(P.REPORTS_ALL);
  const canClass = has(P.REPORTS_CLASS);

  if (!canAll && !canClass) {
    throw AppError.forbidden('Kamu tidak punya akses ke laporan', 'FORBIDDEN');
  }
  if (canAll) {
    return requestedClassId ? [requestedClassId] : null;
  }

  const classIds = await visibleClassIds(actor);
  if (requestedClassId && !classIds.includes(requestedClassId)) {
    throw AppError.forbidden('Kamu tidak punya akses ke kelas ini', 'FORBIDDEN');
  }
  return requestedClassId ? [requestedClassId] : classIds;
}

/** Rekap absensi per siswa & per hari untuk rentang tanggal tertentu. */
async function attendanceReport(actor, { from, to, classId } = {}) {
  const range = { ...defaultRange(), ...(from ? { from } : {}), ...(to ? { to } : {}) };
  if (range.from > range.to) {
    throw AppError.badRequest('Tanggal awal tidak boleh melewati tanggal akhir', 'INVALID_RANGE');
  }

  const classIds = await resolveScope(actor, classId);
  const studentFilter =
    classIds === null
      ? { role: 'siswa', status: { $in: ['active', 'suspended'] } }
      : { role: 'siswa', status: { $in: ['active', 'suspended'] }, classId: { $in: classIds } };

  const students = await User.find(studentFilter)
    .populate('classId', 'name')
    .sort({ name: 1 })
    .limit(MAX_STUDENTS);

  const match = {
    date: { $gte: range.from, $lte: range.to },
    sessionId: null,
    userId: { $in: students.map((student) => student._id) },
  };

  const groupCounts = {
    hadir: { $sum: { $cond: [{ $eq: ['$status', 'hadir'] }, 1, 0] } },
    terlambat: { $sum: { $cond: [{ $eq: ['$status', 'terlambat'] }, 1, 0] } },
    izin: { $sum: { $cond: [{ $eq: ['$status', 'izin'] }, 1, 0] } },
    sakit: { $sum: { $cond: [{ $eq: ['$status', 'sakit'] }, 1, 0] } },
    alpa: { $sum: { $cond: [{ $eq: ['$status', 'alpa'] }, 1, 0] } },
  };

  const [perUser, perDay] = await Promise.all([
    Attendance.aggregate([{ $match: match }, { $group: { _id: '$userId', ...groupCounts } }]),
    Attendance.aggregate([
      { $match: match },
      { $group: { _id: '$date', ...groupCounts } },
      { $sort: { _id: 1 } },
    ]),
  ]);

  const byUser = new Map(perUser.map((row) => [String(row._id), countsFromGroup(row)]));
  const summary = emptyCounts();

  const rows = students.map((student) => {
    const counts = byUser.get(student._id.toString()) ?? emptyCounts();
    const total = totalOf(counts);
    for (const status of STATUSES) summary[status] += counts[status];

    return {
      userId: student._id.toString(),
      name: student.name,
      nis: student.nis ?? '',
      className: student.classId?.name ?? '-',
      accountStatus: student.status,
      ...counts,
      total,
      persenHadir: percentage(counts.hadir + counts.terlambat, total),
    };
  });

  const summaryTotal = totalOf(summary);
  const daily = perDay.map((row) => {
    const counts = countsFromGroup(row);
    return { date: row._id, ...counts, total: totalOf(counts) };
  });

  return {
    range,
    studentCount: rows.length,
    summary: {
      ...summary,
      total: summaryTotal,
      persenHadir: percentage(summary.hadir + summary.terlambat, summaryTotal),
    },
    students: rows,
    daily,
  };
}

/** Rekap absensi sebagai file Excel (sheet siswa + sheet harian). */
async function attendanceXlsx(actor, query) {
  const report = await attendanceReport(actor, query);
  const workbook = new ExcelJS.Workbook();
  workbook.creator = 'SmartAbsen';
  workbook.created = new Date();

  const headerStyle = (row) => {
    row.font = { bold: true };
    row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFEDE7F6' } };
    row.height = 22;
  };

  const studentSheet = workbook.addWorksheet('Rekap Siswa');
  studentSheet.columns = [
    { header: 'No', key: 'no', width: 6 },
    { header: 'Nama', key: 'name', width: 26 },
    { header: 'NIS', key: 'nis', width: 14 },
    { header: 'Kelas', key: 'className', width: 14 },
    { header: 'Hadir', key: 'hadir', width: 10 },
    { header: 'Terlambat', key: 'terlambat', width: 12 },
    { header: 'Izin', key: 'izin', width: 10 },
    { header: 'Sakit', key: 'sakit', width: 10 },
    { header: 'Alpa', key: 'alpa', width: 10 },
    { header: 'Total', key: 'total', width: 10 },
    { header: '% Hadir', key: 'persenHadir', width: 12 },
  ];
  headerStyle(studentSheet.getRow(1));
  report.students.forEach((row, index) => {
    studentSheet.addRow({ no: index + 1, ...row, persenHadir: `${row.persenHadir}%` });
  });
  studentSheet.autoFilter = { from: 'A1', to: 'K1' };
  studentSheet.views = [{ state: 'frozen', ySplit: 1 }];

  const dailySheet = workbook.addWorksheet('Rekap Harian');
  dailySheet.columns = [
    { header: 'Tanggal', key: 'date', width: 16 },
    { header: 'Hadir', key: 'hadir', width: 10 },
    { header: 'Terlambat', key: 'terlambat', width: 12 },
    { header: 'Izin', key: 'izin', width: 10 },
    { header: 'Sakit', key: 'sakit', width: 10 },
    { header: 'Alpa', key: 'alpa', width: 10 },
    { header: 'Total', key: 'total', width: 10 },
  ];
  headerStyle(dailySheet.getRow(1));
  report.daily.forEach((row) => dailySheet.addRow(row));

  return workbook.xlsx.writeBuffer();
}

/** Rekap absensi sebagai PDF. */
async function attendancePdf(actor, query) {
  const report = await attendanceReport(actor, query);
  const { summary, range } = report;

  return buildTablePdf({
    title: 'Laporan Absensi SmartAbsen',
    subtitle: `Periode ${range.from} s/d ${range.to} • ${report.studentCount} siswa`,
    summary: STATUSES.map((status) => `${STATUS_LABELS[status]}: ${summary[status]}`).join(
      '   •   ',
    ) + `   •   Kehadiran: ${summary.persenHadir}%`,
    columns: [
      { header: 'No', key: 'no', width: 5 },
      { header: 'Nama', key: 'name', width: 26 },
      { header: 'NIS', key: 'nis', width: 13 },
      { header: 'Kelas', key: 'className', width: 13 },
      { header: 'Hadir', key: 'hadir', width: 8 },
      { header: 'Terlambat', key: 'terlambat', width: 10 },
      { header: 'Izin', key: 'izin', width: 7 },
      { header: 'Sakit', key: 'sakit', width: 7 },
      { header: 'Alpa', key: 'alpa', width: 7 },
      { header: 'Total', key: 'total', width: 8 },
      { header: '% Hadir', key: 'persen', width: 10 },
    ],
    rows: report.students.map((row, index) => ({
      no: index + 1,
      ...row,
      persen: `${row.persenHadir}%`,
    })),
    footer: `Dicetak dari SmartAbsen pada ${new Date().toISOString().slice(0, 16).replace('T', ' ')} UTC`,
  });
}

/** Ringkasan untuk dashboard admin tingkat sekolah. */
async function dashboard() {
  const today = isoDate(new Date());
  const [users, classCount, subjectCount, todayRows, recentAudit] = await Promise.all([
    userService.accountStats(),
    Class.countDocuments({ isActive: true }),
    Subject.countDocuments({ isActive: true }),
    Attendance.aggregate([
      { $match: { date: today, sessionId: null } },
      { $group: { _id: '$status', count: { $sum: 1 } } },
    ]),
    AuditLog.find().sort({ createdAt: -1 }).limit(8),
  ]);

  const attendanceToday = emptyCounts();
  for (const row of todayRows) {
    if (STATUSES.includes(row._id)) attendanceToday[row._id] = row.count;
  }

  return {
    today,
    users,
    classes: classCount,
    subjects: subjectCount,
    attendanceToday: { ...attendanceToday, total: totalOf(attendanceToday) },
    recentAudit: recentAudit.map((item) => item.toPublicJSON()),
  };
}

module.exports = {
  attendanceReport,
  attendanceXlsx,
  attendancePdf,
  dashboard,
  defaultRange,
};
