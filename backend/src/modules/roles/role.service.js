'use strict';

const Role = require('./role.model');
const AppError = require('../../utils/AppError');
const {
  ROLE_PERMISSIONS,
  ROLE_LABELS,
  ROLE_DESCRIPTIONS,
  ALL_PERMISSIONS,
  permissionsFor,
} = require('../../constants/permissions');
const { ROLES } = require('../../constants/roles');

const CACHE_TTL_MS = 60 * 1000;
const cache = new Map();

/**
 * Permission efektif sebuah role (dokumen DB bila ada, jika tidak konstanta).
 *
 * Dengan `strict: true`, kegagalan membaca koleksi `roles` dilempar ke pemanggil
 * supaya pemanggil bisa menolak akses (fail closed), dan cache dilewati supaya
 * keputusan tidak pernah diambil dari matriks konstanta hasil fallback.
 * Tanpa strict, matriks konstanta dipakai sebagai pengganti agar request tidak
 * ikut gagal.
 */
async function getPermissions(role, { strict = false } = {}) {
  const now = Date.now();
  const cached = cache.get(role);
  if (!strict && cached && cached.expiresAt > now) return cached.permissions;

  let permissions = permissionsFor(role);
  try {
    const doc = await Role.findOne({ name: role }).lean();
    if (doc && Array.isArray(doc.permissions) && doc.permissions.length > 0) {
      permissions = doc.permissions;
    }
  } catch (error) {
    if (strict) throw error;
    // DB bermasalah: pakai matriks konstanta supaya request tidak ikut gagal.
  }

  if (!strict) cache.set(role, { permissions, expiresAt: now + CACHE_TTL_MS });
  return permissions;
}

function invalidateCache() {
  cache.clear();
}

/** Menulis matriks default ke koleksi roles (dipakai seed & test). */
async function seedRoles() {
  let created = 0;
  let updated = 0;
  for (const name of ROLES) {
    const result = await Role.updateOne(
      { name },
      {
        $set: {
          label: ROLE_LABELS[name],
          description: ROLE_DESCRIPTIONS[name],
          permissions: ROLE_PERMISSIONS[name],
          isSystem: true,
        },
      },
      { upsert: true },
    );
    if (result.upsertedCount > 0) created += 1;
    else if (result.modifiedCount > 0) updated += 1;
  }
  invalidateCache();
  return { created, updated };
}

async function listRoles() {
  const docs = await Role.find().lean();
  const byName = new Map(docs.map((doc) => [doc.name, doc]));
  // Role yang belum punya dokumen tetap ditampilkan dari konstanta.
  return ROLES.map((name) => {
    const doc = byName.get(name);
    return {
      name,
      label: doc?.label ?? ROLE_LABELS[name],
      description: doc?.description ?? ROLE_DESCRIPTIONS[name],
      permissions: doc?.permissions ?? ROLE_PERMISSIONS[name],
      isSystem: true,
    };
  });
}

async function updateRole(name, payload) {
  if (!ROLES.includes(name)) {
    throw AppError.notFound('Role tidak ditemukan', 'ROLE_NOT_FOUND');
  }
  if (name === 'super_admin') {
    throw AppError.badRequest('Permission super admin tidak bisa diubah', 'ROLE_LOCKED');
  }

  const doc = await Role.findOne({ name });
  if (!doc) {
    throw AppError.notFound('Role belum diinisialisasi. Jalankan npm run seed.', 'ROLE_NOT_FOUND');
  }

  if (payload.permissions) {
    const invalid = payload.permissions.filter((p) => !ALL_PERMISSIONS.includes(p));
    if (invalid.length > 0) {
      throw AppError.badRequest(`Permission tidak dikenal: ${invalid.join(', ')}`, 'INVALID_PERMISSION');
    }
    doc.permissions = [...new Set(payload.permissions)];
  }
  if (payload.label !== undefined) doc.label = payload.label;
  if (payload.description !== undefined) doc.description = payload.description;

  await doc.save();
  invalidateCache();
  return doc.toPublicJSON();
}

module.exports = {
  getPermissions,
  invalidateCache,
  seedRoles,
  listRoles,
  updateRole,
};
