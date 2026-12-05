'use strict';

const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');

const env = require('./config/env');
const AppError = require('./utils/AppError');
const { sendSuccess } = require('./utils/response');
const { apiLimiter } = require('./middlewares/rateLimit');
const { notFoundHandler, errorHandler } = require('./middlewares/errorHandler');

const authRoutes = require('./modules/auth/auth.routes');
const userRoutes = require('./modules/users/user.routes');
const classRoutes = require('./modules/classes/class.routes');
const subjectRoutes = require('./modules/subjects/subject.routes');
const scheduleRoutes = require('./modules/schedules/schedule.routes');
const attendanceRoutes = require('./modules/attendances/attendance.routes');
const faceRoutes = require('./modules/faces/face.routes');
const reportRoutes = require('./modules/reports/report.routes');
const roleRoutes = require('./modules/roles/role.routes');
const auditRoutes = require('./modules/audit/audit.routes');
const settingRoutes = require('./modules/settings/setting.routes');

const allowedOrigins = env.CORS_ORIGINS.split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

/**
 * CORS ketat: aplikasi mobile tidak mengirim header Origin (diizinkan),
 * sedangkan browser hanya diizinkan dari daftar CORS_ORIGINS.
 */
const corsOptions = {
  origin(origin, callback) {
    if (!origin) return callback(null, true);
    if (allowedOrigins.includes(origin)) return callback(null, true);
    return callback(
      AppError.forbidden(`Origin ${origin} tidak diizinkan`, 'CORS_FORBIDDEN'),
    );
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Device-Id', 'X-Device-Name'],
};

function createApp() {
  const app = express();

  // Di belakang reverse proxy (Render/Railway) agar req.ip & rate limit benar.
  app.set('trust proxy', 1);
  app.disable('x-powered-by');

  app.use(helmet());
  app.use(cors(corsOptions));
  app.use(express.json({ limit: '2mb' }));
  app.use(express.urlencoded({ extended: true, limit: '2mb' }));

  if (env.NODE_ENV !== 'test') {
    app.use(morgan(env.NODE_ENV === 'production' ? 'combined' : 'dev'));
  }

  app.get('/api/v1/health', (req, res) =>
    sendSuccess(res, {
      status: 'ok',
      uptime: Math.round(process.uptime()),
      timestamp: new Date().toISOString(),
    }),
  );

  app.use('/api/v1', apiLimiter);
  app.use('/api/v1/auth', authRoutes);
  app.use('/api/v1/users', userRoutes);
  app.use('/api/v1/classes', classRoutes);
  app.use('/api/v1/subjects', subjectRoutes);
  app.use('/api/v1/schedules', scheduleRoutes);
  app.use('/api/v1/attendances', attendanceRoutes);
  app.use('/api/v1/faces', faceRoutes);
  app.use('/api/v1/reports', reportRoutes);
  app.use('/api/v1/roles', roleRoutes);
  app.use('/api/v1/audit-logs', auditRoutes);
  app.use('/api/v1/settings', settingRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}

module.exports = { createApp };
