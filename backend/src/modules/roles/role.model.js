'use strict';

const mongoose = require('mongoose');
const { ROLES } = require('../../constants/roles');

/**
 * Dokumen role — cerminan matriks RBAC yang bisa disesuaikan super admin.
 * Nilai default-nya berasal dari `constants/permissions.js`.
 */
const roleSchema = new mongoose.Schema(
  {
    name: { type: String, enum: ROLES, required: true, unique: true },
    label: { type: String, required: true },
    description: { type: String, default: '' },
    permissions: { type: [String], default: [] },
    isSystem: { type: Boolean, default: true },
  },
  { timestamps: true },
);

roleSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    name: this.name,
    label: this.label,
    description: this.description,
    permissions: this.permissions,
    isSystem: this.isSystem,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.model('Role', roleSchema);
