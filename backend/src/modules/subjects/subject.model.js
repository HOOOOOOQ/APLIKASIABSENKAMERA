'use strict';

const mongoose = require('mongoose');

const subjectSchema = new mongoose.Schema(
  {
    code: { type: String, required: true, unique: true, uppercase: true, trim: true },
    name: { type: String, required: true, trim: true },
    description: { type: String, default: '', trim: true },
    teacherIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true },
);

subjectSchema.methods.toPublicJSON = function toPublicJSON() {
  const teachers = (this.teacherIds || [])
    .filter((teacher) => teacher && typeof teacher === 'object' && teacher._id)
    .map((teacher) => ({
      id: teacher._id.toString(),
      name: teacher.name,
      email: teacher.email,
    }));

  return {
    id: this._id.toString(),
    code: this.code,
    name: this.name,
    description: this.description,
    isActive: this.isActive,
    // Bila belum di-populate, kirim ID saja.
    teachers:
      teachers.length > 0
        ? teachers
        : (this.teacherIds || []).map((id) => ({ id: id.toString(), name: null, email: null })),
  };
};

module.exports = mongoose.model('Subject', subjectSchema);
