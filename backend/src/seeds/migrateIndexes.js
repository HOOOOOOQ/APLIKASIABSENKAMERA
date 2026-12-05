'use strict';

/**
 * Migrasi index:
 *   - Menghapus index unik sparse lama pada koleksi `users` (nis_1, nip_1,
 *     googleId_1). Sparse index mengindeks nilai null, sehingga dua akun tanpa
 *     NIS/NIP/Google bentrok (E11000). Diganti partial index `$type: 'string'`.
 *   - Membuat index untuk seluruh model.
 *
 * Dijalankan otomatis saat connectDatabase() di development/test.
 * Di production (autoIndex: false) jalankan manual: npm run migrate
 */
const mongoose = require('mongoose');
const logger = require('../config/logger');

const LEGACY_USER_INDEXES = ['nis_1', 'nip_1', 'googleId_1'];

function loadModels() {
  return [
    require('../modules/users/user.model'),
    require('../modules/devices/device.model'),
    require('../modules/classes/class.model'),
    require('../modules/subjects/subject.model'),
    require('../modules/schedules/schedule.model'),
    require('../modules/attendances/attendance.model'),
    require('../modules/roles/role.model'),
    require('../modules/audit/audit.model'),
    require('../modules/settings/setting.model'),
  ];
}

async function migrateIndexes() {
  const users = mongoose.connection.collection('users');

  let existing = [];
  try {
    existing = await users.indexes();
  } catch (error) {
    // Koleksi belum ada — aman, index dibuat oleh createIndexes() di bawah.
  }

  for (const index of existing) {
    if (!LEGACY_USER_INDEXES.includes(index.name)) continue;
    if (index.partialFilterExpression) continue; // sudah versi baru
    await users.dropIndex(index.name);
    logger.warn(`Index lama ${index.name} (unique sparse) dihapus, diganti partial index`);
  }

  for (const model of loadModels()) {
    await model.createIndexes();
  }
}

async function run() {
  const { connectDatabase, disconnectDatabase } = require('../config/database');
  await connectDatabase();
  await migrateIndexes();
  logger.info('Migrasi index selesai');
  await disconnectDatabase();
}

if (require.main === module) {
  run().catch(async (error) => {
    logger.error('Migrasi index gagal:', error);
    await mongoose.disconnect().catch(() => null);
    process.exit(1);
  });
}

module.exports = { migrateIndexes, LEGACY_USER_INDEXES };
