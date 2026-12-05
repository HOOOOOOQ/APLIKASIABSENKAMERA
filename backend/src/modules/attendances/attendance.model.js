'use strict';

const mongoose = require('mongoose');

const ATTENDANCE_STATUSES = ['hadir', 'terlambat', 'izin', 'sakit', 'alpa'];
const ATTENDANCE_METHODS = ['face', 'qr', 'manual'];

const STATUS_LABELS = {
  hadir: 'Hadir',
  terlambat: 'Terlambat',
  izin: 'Izin',
  sakit: 'Sakit',
  alpa: 'Alpa',
};

/**
 * Catatan absensi.
 * - Absensi harian (masuk/pulang): `sessionId` null, unik per user + tanggal.
 * - Absensi per mata pelajaran: `sessionId` terisi, unik per user + sesi.
 */
const attendanceSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    classId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Class',
      default: null,
      index: true,
    },
    date: { type: String, required: true }, // YYYY-MM-DD
    status: { type: String, enum: ATTENDANCE_STATUSES, required: true },
    checkInAt: { type: Date, default: null },
    checkOutAt: { type: Date, default: null },
    // Sesi absensi per mata pelajaran belum punya model (direncanakan di fase
    // berikutnya). Selama modelnya belum ada, `ref` sengaja dikosongkan supaya
    // `populate('sessionId')` tidak melempar MissingSchemaError.
    sessionId: {
      type: mongoose.Schema.Types.ObjectId,
      default: null,
    },
    method: { type: String, enum: ATTENDANCE_METHODS, default: 'manual' },
    note: { type: String, default: null, trim: true, maxlength: 300 },
    latitude: { type: Number, default: null },
    longitude: { type: Number, default: null },
    deviceId: { type: String, default: null },
    // Bukti absensi lewat kamera (Fase 3).
    distanceMeters: { type: Number, default: null }, // jarak ke titik geofence sekolah
    locationAccuracy: { type: Number, default: null }, // akurasi GPS dalam meter
    faceDistance: { type: Number, default: null }, // jarak descriptor wajah (makin kecil makin mirip)
    livenessChallenges: { type: [String], default: [] },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true },
);

attendanceSchema.index(
  { userId: 1, date: 1 },
  { unique: true, partialFilterExpression: { sessionId: null } },
);
attendanceSchema.index(
  { userId: 1, sessionId: 1 },
  { unique: true, partialFilterExpression: { sessionId: { $type: 'objectId' } } },
);
attendanceSchema.index({ classId: 1, date: 1 });
attendanceSchema.index({ date: 1, status: 1 });

function refSummary(value, fields) {
  if (value && typeof value === 'object' && value._id) {
    const result = { id: value._id.toString() };
    for (const field of fields) result[field] = value[field] ?? null;
    return result;
  }
  return value ? { id: value.toString() } : null;
}

attendanceSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    user: refSummary(this.userId, ['name', 'email', 'nis']),
    class: refSummary(this.classId, ['name']),
    date: this.date,
    status: this.status,
    statusLabel: STATUS_LABELS[this.status] ?? this.status,
    checkInAt: this.checkInAt,
    checkOutAt: this.checkOutAt,
    sessionId: this.sessionId ? this.sessionId.toString() : null,
    method: this.method,
    note: this.note,
    latitude: this.latitude,
    longitude: this.longitude,
    distanceMeters: this.distanceMeters,
    locationAccuracy: this.locationAccuracy,
    createdAt: this.createdAt,
  };
};

module.exports = mongoose.model('Attendance', attendanceSchema);
module.exports.ATTENDANCE_STATUSES = ATTENDANCE_STATUSES;
module.exports.ATTENDANCE_METHODS = ATTENDANCE_METHODS;
module.exports.STATUS_LABELS = STATUS_LABELS;
