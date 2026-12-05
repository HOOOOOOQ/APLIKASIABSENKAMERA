'use strict';

const mongoose = require('mongoose');

/**
 * Sesi login per perangkat. Setiap login membuat satu dokumen.
 * Mulai Fase 3, `deviceId` dipakai untuk aturan 1 akun = 1 perangkat.
 */
const deviceSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    deviceId: { type: String, default: null, index: true },
    deviceName: { type: String, default: 'Perangkat tidak dikenal' },
    platform: { type: String, default: 'unknown' },
    ipAddress: { type: String, default: null },
    userAgent: { type: String, default: null },

    // Hash SHA-256 dari refresh token (token asli tidak disimpan).
    refreshTokenHash: { type: String, required: true, index: true },

    isActive: { type: Boolean, default: true },
    lastActiveAt: { type: Date, default: Date.now },
    revokedAt: { type: Date, default: null },
    expiresAt: { type: Date, required: true },
  },
  { timestamps: true },
);

// TTL: MongoDB otomatis menghapus sesi kedaluwarsa.
deviceSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });
deviceSchema.index({ userId: 1, isActive: 1 });

deviceSchema.methods.toPublicJSON = function toPublicJSON(currentSessionId = null) {
  return {
    id: this._id.toString(),
    deviceName: this.deviceName,
    platform: this.platform,
    ipAddress: this.ipAddress,
    lastActiveAt: this.lastActiveAt,
    createdAt: this.createdAt,
    isCurrent: currentSessionId ? this._id.toString() === currentSessionId : false,
  };
};

module.exports = mongoose.model('Device', deviceSchema);
