'use strict';

const mongoose = require('mongoose');

const scheduleSchema = new mongoose.Schema(
  {
    classId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Class',
      required: true,
      index: true,
    },
    subjectId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Subject',
      required: true,
    },
    teacherId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    dayOfWeek: { type: Number, required: true, min: 1, max: 7 }, // 1 = Senin
    startTime: { type: String, required: true }, // HH:mm
    endTime: { type: String, required: true }, // HH:mm
    room: { type: String, default: null, trim: true },
    academicYear: { type: String, default: '2026/2027', trim: true },
    semester: { type: String, enum: ['ganjil', 'genap'], default: 'ganjil' },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true },
);

scheduleSchema.index({ classId: 1, dayOfWeek: 1, startTime: 1 });
scheduleSchema.index({ teacherId: 1, dayOfWeek: 1, startTime: 1 });

function refSummary(value, fields) {
  if (value && typeof value === 'object' && value._id) {
    const result = { id: value._id.toString() };
    for (const field of fields) result[field] = value[field] ?? null;
    return result;
  }
  return value ? { id: value.toString() } : null;
}

scheduleSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    class: refSummary(this.classId, ['name', 'level']),
    subject: refSummary(this.subjectId, ['code', 'name']),
    teacher: refSummary(this.teacherId, ['name', 'email']),
    dayOfWeek: this.dayOfWeek,
    startTime: this.startTime,
    endTime: this.endTime,
    room: this.room,
    academicYear: this.academicYear,
    semester: this.semester,
    isActive: this.isActive,
  };
};

module.exports = mongoose.model('Schedule', scheduleSchema);
