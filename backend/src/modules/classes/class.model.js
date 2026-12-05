'use strict';

const mongoose = require('mongoose');

const classSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, unique: true },
    level: { type: String, default: null, trim: true }, // X / XI / XII
    major: { type: String, default: null, trim: true }, // IPA / IPS / Kejuruan
    academicYear: { type: String, default: null, trim: true }, // 2026/2027
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true },
);

classSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    name: this.name,
    level: this.level,
    major: this.major,
    academicYear: this.academicYear,
  };
};

module.exports = mongoose.model('Class', classSchema);
