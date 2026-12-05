'use strict';

const mongoose = require('mongoose');

const classSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, unique: true },
    level: { type: String, default: null, trim: true }, // X / XI / XII
    major: { type: String, default: null, trim: true }, // IPA / IPS / Kejuruan
    academicYear: { type: String, default: null, trim: true }, // 2026/2027
    waliKelasId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    capacity: { type: Number, default: 36, min: 1, max: 100 },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true },
);

classSchema.methods.toPublicJSON = function toPublicJSON(extra = {}) {
  const wali = this.waliKelasId;
  let waliKelas = null;
  if (wali && typeof wali === 'object' && wali._id) {
    waliKelas = { id: wali._id.toString(), name: wali.name || null, email: wali.email || null };
  } else if (wali) {
    waliKelas = { id: wali.toString(), name: null, email: null };
  }

  return {
    id: this._id.toString(),
    name: this.name,
    level: this.level,
    major: this.major,
    academicYear: this.academicYear,
    waliKelas,
    capacity: this.capacity,
    isActive: this.isActive,
    ...extra,
  };
};

module.exports = mongoose.model('Class', classSchema);
