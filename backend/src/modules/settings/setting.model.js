'use strict';

const mongoose = require('mongoose');

/**
 * Pengaturan sekolah (dokumen tunggal dengan key 'school').
 * Geofence & jam absensi dipakai pada Fase 3 (absensi wajah + lokasi).
 */
const settingSchema = new mongoose.Schema(
  {
    key: { type: String, default: 'school', unique: true },
    schoolName: { type: String, default: 'SmartAbsen School', trim: true },
    npsn: { type: String, default: null, trim: true },
    address: { type: String, default: null, trim: true },
    academicYear: { type: String, default: '2026/2027', trim: true },
    semester: { type: String, enum: ['ganjil', 'genap'], default: 'ganjil' },
    geofence: {
      latitude: { type: Number, default: 0 },
      longitude: { type: Number, default: 0 },
      radiusMeters: { type: Number, default: 150, min: 10, max: 5000 },
    },
    attendance: {
      checkInStart: { type: String, default: '06:00' },
      checkInEnd: { type: String, default: '08:00' },
      lateAfter: { type: String, default: '07:15' },
      checkOutStart: { type: String, default: '14:00' },
      checkOutEnd: { type: String, default: '16:00' },
    },
    updatedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true },
);

settingSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    schoolName: this.schoolName,
    npsn: this.npsn,
    address: this.address,
    academicYear: this.academicYear,
    semester: this.semester,
    geofence: {
      latitude: this.geofence?.latitude ?? 0,
      longitude: this.geofence?.longitude ?? 0,
      radiusMeters: this.geofence?.radiusMeters ?? 150,
    },
    attendance: {
      checkInStart: this.attendance?.checkInStart ?? '06:00',
      checkInEnd: this.attendance?.checkInEnd ?? '08:00',
      lateAfter: this.attendance?.lateAfter ?? '07:15',
      checkOutStart: this.attendance?.checkOutStart ?? '14:00',
      checkOutEnd: this.attendance?.checkOutEnd ?? '16:00',
    },
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.model('Setting', settingSchema);
