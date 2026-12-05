'use strict';

const mongoose = require('mongoose');
const { ROLES, ACCOUNT_STATUSES } = require('../../constants/roles');

const resetOtpSchema = new mongoose.Schema(
  {
    codeHash: { type: String, default: null },
    expiresAt: { type: Date, default: null },
    attempts: { type: Number, default: 0 },
  },
  { _id: false },
);

const profileSchema = new mongoose.Schema(
  {
    phone: { type: String, default: null, trim: true },
    bio: { type: String, default: null, trim: true, maxlength: 500 },
    birthDate: { type: Date, default: null },
    address: { type: String, default: null, trim: true, maxlength: 500 },
  },
  { _id: false },
);

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 120 },
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
      index: true,
    },
    // Hash bcrypt; tidak pernah dikirim ke klien (select: false).
    passwordHash: { type: String, default: null, select: false },
    // Unik hanya untuk akun yang pernah login dengan Google (lihat index di bawah).
    googleId: { type: String, default: null },

    avatarUrl: { type: String, default: null },

    // Role final ditetapkan admin. Hanya berlaku penuh saat status === 'active'.
    role: { type: String, enum: ROLES, default: 'siswa', index: true },
    // Role yang diminta pengguna saat onboarding.
    requestedRole: { type: String, enum: [...ROLES, null], default: null },
    status: {
      type: String,
      enum: ACCOUNT_STATUSES,
      default: 'pending',
      index: true,
    },
    needsOnboarding: { type: Boolean, default: true },
    rejectionReason: { type: String, default: null },

    // Jabatan (title) ditetapkan admin, mis. "Kepala Laboratorium".
    title: { type: String, default: null, trim: true, maxlength: 120 },
    nis: { type: String, default: null, trim: true },
    nip: { type: String, default: null, trim: true },
    classId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Class',
      default: null,
      index: true,
    },
    // Untuk orang tua: NIS anak yang dipantau (akan ditautkan admin ke user siswa).
    childNis: { type: String, default: null, trim: true },

    profile: { type: profileSchema, default: () => ({}) },

    emailVerified: { type: Boolean, default: false },
    faceRegistered: { type: Boolean, default: false },

    // OTP lupa password (hash, bukan plaintext).
    resetOtp: { type: resetOtpSchema, default: () => ({}), select: false },

    lastLoginAt: { type: Date, default: null },
  },
  { timestamps: true },
);

// Index pendukung query admin (filter role + status).
userSchema.index({ role: 1, status: 1 });

// Index unik memakai partial filter, bukan `sparse`. Sparse index tetap
// mengindeks dokumen yang field-nya bernilai null, sehingga dua akun tanpa
// NIS/NIP/Google akan bentrok (E11000). Partial `$type: 'string'` hanya
// mengindeks nilai string.
userSchema.index(
  { googleId: 1 },
  { unique: true, partialFilterExpression: { googleId: { $type: 'string' } } },
);
userSchema.index({ nis: 1 }, { unique: true, partialFilterExpression: { nis: { $type: 'string' } } });
userSchema.index({ nip: 1 }, { unique: true, partialFilterExpression: { nip: { $type: 'string' } } });

/** Bentuk JSON aman untuk dikirim ke klien. */
userSchema.methods.toPublicJSON = function toPublicJSON() {
  const classInfo = this.classId;
  let classData = null;
  if (classInfo && typeof classInfo === 'object' && classInfo._id) {
    classData = { id: classInfo._id.toString(), name: classInfo.name || null };
  } else if (classInfo) {
    classData = { id: classInfo.toString(), name: null };
  }

  return {
    id: this._id.toString(),
    name: this.name,
    email: this.email,
    role: this.role,
    requestedRole: this.requestedRole,
    status: this.status,
    needsOnboarding: this.needsOnboarding,
    rejectionReason: this.rejectionReason,
    title: this.title,
    nis: this.nis,
    nip: this.nip,
    class: classData,
    childNis: this.childNis,
    avatarUrl: this.avatarUrl,
    phone: this.profile?.phone ?? null,
    bio: this.profile?.bio ?? null,
    birthDate: this.profile?.birthDate ?? null,
    address: this.profile?.address ?? null,
    emailVerified: this.emailVerified,
    faceRegistered: this.faceRegistered,
    lastLoginAt: this.lastLoginAt,
    createdAt: this.createdAt,
  };
};

module.exports = mongoose.model('User', userSchema);
