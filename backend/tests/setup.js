'use strict';

// Environment minimal untuk test (tanpa file .env).
process.env.NODE_ENV = 'test';
process.env.JWT_ACCESS_SECRET = process.env.JWT_ACCESS_SECRET || 'test-access-secret-'.repeat(3);
process.env.JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'test-refresh-secret-'.repeat(3);
process.env.JWT_ACCESS_EXPIRES_IN = '15m';
process.env.JWT_REFRESH_EXPIRES_IN = '30d';
process.env.OTP_DEBUG = 'false';
process.env.OTP_RATE_LIMIT_MAX = '1000';
