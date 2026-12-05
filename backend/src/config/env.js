'use strict';

const path = require('path');
const dotenv = require('dotenv');
const { z } = require('zod');

dotenv.config({ path: path.resolve(process.cwd(), '.env') });

const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(4000),

    MONGODB_URI: z.string().min(1).default('mongodb://127.0.0.1:27017/smartabsen'),

    JWT_ACCESS_SECRET: z.string().min(32, 'JWT_ACCESS_SECRET minimal 32 karakter'),
    JWT_REFRESH_SECRET: z.string().min(32, 'JWT_REFRESH_SECRET minimal 32 karakter'),
    JWT_ACCESS_EXPIRES_IN: z.string().default('15m'),
    JWT_REFRESH_EXPIRES_IN: z.string().default('30d'),

    GOOGLE_CLIENT_ID: z.string().default(''),

    CORS_ORIGINS: z.string().default(''),

    RATE_LIMIT_WINDOW_MS: z.coerce.number().int().positive().default(15 * 60 * 1000),
    RATE_LIMIT_MAX: z.coerce.number().int().positive().default(200),
    AUTH_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(20),

    // Absensi wajah (Fase 3)
    SCHOOL_TIMEZONE: z.string().min(1).default('Asia/Jakarta'),
    // Jarak Euclidean maksimum antara descriptor wajah saat absen dan descriptor
    // yang terdaftar. Makin kecil makin ketat (0.4 ≈ toleransi ketat).
    FACE_MATCH_MAX_DISTANCE: z.coerce.number().min(0.1).max(1).default(0.4),
    ATTENDANCE_REQUIRE_GEOFENCE: z.enum(['true', 'false']).default('true'),
    ATTENDANCE_ENFORCE_TIME_WINDOW: z.enum(['true', 'false']).default('true'),
    ATTENDANCE_MAX_GPS_ACCURACY_M: z.coerce.number().positive().default(100),
    ATTENDANCE_RATE_LIMIT_WINDOW_MS: z.coerce.number().int().positive().default(5 * 60 * 1000),
    ATTENDANCE_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(12),

    SMTP_HOST: z.string().default(''),
    SMTP_PORT: z.coerce.number().int().positive().default(587),
    SMTP_SECURE: z.enum(['true', 'false']).default('false'),
    SMTP_USER: z.string().default(''),
    SMTP_PASS: z.string().default(''),
    SMTP_FROM: z.string().default('SmartAbsen <no-reply@smartabsen.sch.id>'),

    OTP_TTL_MINUTES: z.coerce.number().int().positive().default(10),
    OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
    OTP_RATE_LIMIT_WINDOW_MS: z.coerce.number().int().positive().default(10 * 60 * 1000),
    OTP_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(5),
    OTP_DEBUG: z.enum(['true', 'false']).default('false'),

    SUPER_ADMIN_NAME: z.string().default('Super Admin'),
    SUPER_ADMIN_EMAIL: z.string().email().default('admin@smartabsen.sch.id'),
    SUPER_ADMIN_PASSWORD: z.string().default(''),
    SEED_DEMO_PASSWORD: z.string().default(''),
  })
  .superRefine((env, ctx) => {
    if (env.NODE_ENV === 'production' && !process.env.MONGODB_URI) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['MONGODB_URI'],
        message: 'MONGODB_URI wajib diisi pada environment production',
      });
    }
    if (env.NODE_ENV === 'production' && env.OTP_DEBUG === 'true') {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['OTP_DEBUG'],
        message: 'OTP_DEBUG tidak boleh aktif pada production',
      });
    }
  });

const parsed = envSchema.safeParse(process.env);
if (!parsed.success) {
  const details = parsed.error.issues
    .map((issue) => `  - ${issue.path.join('.') || '(root)'}: ${issue.message}`)
    .join('\n');
  // eslint-disable-next-line no-console
  console.error(`Konfigurasi environment tidak valid:\n${details}`);
  process.exit(1);
}

module.exports = parsed.data;
