'use strict';

const mongoose = require('mongoose');

/**
 * Profil wajah pengguna.
 *
 * Yang disimpan hanya descriptor (vektor 128 angka hasil model face
 * recognition), bukan foto. Foto yang dikirim saat pendaftaran maupun absen
 * diproses di memori lalu dibuang.
 */
const faceProfileSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true,
    },
    // select: false supaya descriptor tidak ikut terbawa pada query biasa.
    descriptors: {
      type: [[Number]],
      required: true,
      select: false,
    },
    model: { type: String, default: 'face-api-resnet34-128' },
    sampleCount: { type: Number, required: true },
    enrolledAt: { type: Date, default: Date.now },
    updatedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true },
);

faceProfileSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    registered: true,
    sampleCount: this.sampleCount,
    model: this.model,
    enrolledAt: this.enrolledAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.model('FaceProfile', faceProfileSchema);
