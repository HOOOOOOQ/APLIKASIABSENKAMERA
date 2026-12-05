'use strict';

const express = require('express');

const controller = require('./auth.controller');
const validate = require('../../middlewares/validate').validate;
const { requireAuth } = require('../../middlewares/auth');
const { authLimiter, otpLimiter } = require('../../middlewares/rateLimit');
const schemas = require('./auth.validation');

const router = express.Router();

// Endpoint publik (dengan rate limit ketat)
router.post('/register', authLimiter, validate(schemas.registerSchema), controller.register);
router.post('/login', authLimiter, validate(schemas.loginSchema), controller.login);
router.post('/google', authLimiter, validate(schemas.googleSchema), controller.google);
router.post('/refresh', validate(schemas.refreshSchema), controller.refresh);

// Lupa password (OTP email)
router.post(
  '/forgot-password',
  otpLimiter,
  validate(schemas.forgotPasswordSchema),
  controller.forgotPassword,
);
router.post('/verify-otp', otpLimiter, validate(schemas.verifyOtpSchema), controller.verifyOtp);
router.post(
  '/reset-password',
  otpLimiter,
  validate(schemas.resetPasswordSchema),
  controller.resetPassword,
);

// Endpoint terproteksi
router.get('/me', requireAuth, controller.me);
router.post('/logout', requireAuth, controller.logout);
router.post('/logout-all', requireAuth, controller.logoutAll);
router.get('/sessions', requireAuth, controller.sessions);
router.delete('/sessions/:id', requireAuth, controller.revokeSession);

module.exports = router;
