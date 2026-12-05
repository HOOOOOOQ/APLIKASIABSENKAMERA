'use strict';

const mongoose = require('mongoose');

/**
 * Audit log — jejak setiap aksi penting (siapa, kapan, terhadap apa).
 * Data aktor disimpan sebagai snapshot supaya tetap terbaca walau user dihapus.
 */
const auditSchema = new mongoose.Schema(
  {
    actorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    actorName: { type: String, default: 'Sistem' },
    actorRole: { type: String, default: null },

    // Contoh: user.approve, class.create, report.export
    action: { type: String, required: true, index: true },
    targetType: { type: String, default: null, index: true },
    targetId: { type: mongoose.Schema.Types.ObjectId, default: null, index: true },
    targetLabel: { type: String, default: null },

    metadata: { type: mongoose.Schema.Types.Mixed, default: () => ({}) },
    ipAddress: { type: String, default: null },
    userAgent: { type: String, default: null },
  },
  { timestamps: true },
);

auditSchema.index({ createdAt: -1 });
auditSchema.index({ action: 1, createdAt: -1 });

auditSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    actorId: this.actorId ? this.actorId.toString() : null,
    actorName: this.actorName,
    actorRole: this.actorRole,
    action: this.action,
    targetType: this.targetType,
    targetId: this.targetId ? this.targetId.toString() : null,
    targetLabel: this.targetLabel,
    metadata: this.metadata,
    ipAddress: this.ipAddress,
    createdAt: this.createdAt,
  };
};

module.exports = mongoose.model('AuditLog', auditSchema);
