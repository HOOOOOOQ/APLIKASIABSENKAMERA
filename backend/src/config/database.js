'use strict';

const mongoose = require('mongoose');
const env = require('./env');
const logger = require('./logger');

async function connectDatabase() {
  mongoose.set('strictQuery', true);
  await mongoose.connect(env.MONGODB_URI, {
    // Index dibuat otomatis di dev/test; di production jalankan migrasi index
    // secara terkontrol (autoIndex: false) supaya tidak membebani Atlas.
    autoIndex: env.NODE_ENV !== 'production',
    serverSelectionTimeoutMS: 10000,
  });
  logger.info(`MongoDB terhubung (db: ${mongoose.connection.name})`);

  if (env.NODE_ENV !== 'production') {
    try {
      const { migrateIndexes } = require('../seeds/migrateIndexes');
      await migrateIndexes();
    } catch (error) {
      // Index hanya optimisation/per constraint; aplikasi tetap jalan tanpa itu.
      logger.error('Migrasi index otomatis gagal:', error.message);
    }
  }
}

async function disconnectDatabase() {
  await mongoose.disconnect();
}

module.exports = { connectDatabase, disconnectDatabase };
