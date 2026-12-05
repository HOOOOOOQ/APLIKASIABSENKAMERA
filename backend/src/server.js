'use strict';

const { createApp } = require('./app');
const env = require('./config/env');
const logger = require('./config/logger');
const { connectDatabase, disconnectDatabase } = require('./config/database');

async function bootstrap() {
  await connectDatabase();

  const app = createApp();
  const server = app.listen(env.PORT, '0.0.0.0', () => {
    logger.info(`SmartAbsen API berjalan di http://0.0.0.0:${env.PORT} (${env.NODE_ENV})`);
  });

  const shutdown = async (signal) => {
    logger.info(`${signal} diterima — mematikan server...`);
    server.close(async () => {
      await disconnectDatabase();
      logger.info('Server berhenti dengan bersih');
      process.exit(0);
    });
    // Paksa keluar bila ada koneksi yang menggantung.
    setTimeout(() => process.exit(1), 10000).unref();
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('unhandledRejection', (reason) => {
    logger.error('Unhandled rejection:', reason);
  });
}

bootstrap().catch((error) => {
  logger.error('Gagal menjalankan server:', error);
  process.exit(1);
});
