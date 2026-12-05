'use strict';

const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const { OAuth2Client } = require('google-auth-library');

const env = require('../../config/env');
const AppError = require('../../utils/AppError');
const User = require('../users/user.model');
const deviceService = require('../devices/device.service');
const {
  signAccessToken,
  signRefreshToken,
  verifyAccessToken,
  verifyRefreshToken,
  hashToken,
  accessTokenExpiresInSeconds,
  refreshTokenExpiryDate,
} = require('../../utils/jwt');
const { generateOtp, hashOtp, timingSafeEqualHex } = require('../../utils/otp');
const { sendMail } = require('../../utils/mailer');

const BCRYPT_ROUNDS = 12;
const RESET_TOKEN_EXPIRES_IN = '10m';
/**
 * Aturan 1 akun = 1 perangkat: login baru mencabut sesi lain, kecuali untuk
 * role di bawah (super admin butuh akses mobile + web sekaligus).
 */
const MULTI_DEVICE_ROLES = ['super_admin'];
const oauthClient = new OAuth2Client(env.GOOGLE_CLIENT_ID || undefined);

/** Membuat access + refresh token dan menyimpan sesi perangkat. */
async function issueSession(user, meta) {
  const sessionId = new mongoose.Types.ObjectId().toString();
  const accessToken = signAccessToken({
    sub: user._id.toString(),
    role: user.role,
    status: user.status,
    sid: sessionId,
  });
  const refreshToken = signRefreshToken({ sub: user._id.toString(), sid: sessionId });

  const session = await deviceService.createSession({
    userId: user._id,
    sessionId,
    refreshTokenHash: hashToken(refreshToken),
    meta,
  });
  if (!MULTI_DEVICE_ROLES.includes(user.role)) {
    await deviceService.revokeOtherSessions(user._id, session._id);
  }

  return {
    accessToken,
    refreshToken,
    expiresIn: accessTokenExpiresInSeconds(),
  };
}

function assertNotSuspended(user) {
  if (user.status === 'suspended') {
    throw AppError.forbidden('Akun ditangguhkan oleh admin', 'ACCOUNT_SUSPENDED');
  }
}

async function register({ name, email, password, meta }) {
  const existing = await User.findOne({ email });
  if (existing) {
    throw AppError.conflict('Email sudah terdaftar', 'EMAIL_TAKEN');
  }

  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);
  let user;
  try {
    user = await User.create({
      name,
      email,
      passwordHash,
      status: 'pending',
      needsOnboarding: true,
      lastLoginAt: new Date(),
    });
  } catch (error) {
    if (error.code === 11000) {
      throw AppError.conflict('Email sudah terdaftar', 'EMAIL_TAKEN');
    }
    throw error;
  }

  const tokens = await issueSession(user, meta);
  await user.populate('classId', 'name');
  return { user: user.toPublicJSON(), tokens, isNewUser: true };
}

async function loginWithEmail({ email, password, meta }) {
  const user = await User.findOne({ email }).select('+passwordHash');
  if (!user) {
    throw AppError.unauthorized('Email atau password salah', 'INVALID_CREDENTIALS');
  }
  if (!user.passwordHash) {
    throw AppError.unauthorized(
      'Akun ini terdaftar melalui Google. Silakan masuk dengan Google.',
      'USE_GOOGLE_LOGIN',
    );
  }

  const valid = await bcrypt.compare(password, user.passwordHash);
  if (!valid) {
    throw AppError.unauthorized('Email atau password salah', 'INVALID_CREDENTIALS');
  }
  assertNotSuspended(user);

  user.lastLoginAt = new Date();
  await user.save();

  const tokens = await issueSession(user, meta);
  await user.populate('classId', 'name');
  return { user: user.toPublicJSON(), tokens, isNewUser: false };
}

async function loginWithGoogle({ idToken, meta }) {
  if (!env.GOOGLE_CLIENT_ID) {
    throw AppError.internal(
      'GOOGLE_CLIENT_ID belum dikonfigurasi di server',
      'GOOGLE_NOT_CONFIGURED',
    );
  }

  let payload;
  try {
    const ticket = await oauthClient.verifyIdToken({
      idToken,
      audience: env.GOOGLE_CLIENT_ID,
    });
    payload = ticket.getPayload();
  } catch (error) {
    throw AppError.unauthorized('Token Google tidak valid', 'INVALID_GOOGLE_TOKEN');
  }

  if (!payload || !payload.sub || !payload.email) {
    throw AppError.unauthorized('Token Google tidak lengkap', 'INVALID_GOOGLE_TOKEN');
  }
  if (!payload.email_verified) {
    throw AppError.unauthorized(
      'Email Google belum terverifikasi',
      'GOOGLE_EMAIL_UNVERIFIED',
    );
  }

  const email = payload.email.toLowerCase();
  let user = await User.findOne({ $or: [{ googleId: payload.sub }, { email }] });
  let isNewUser = false;

  if (!user) {
    try {
      user = await User.create({
        name: payload.name || email.split('@')[0],
        email,
        googleId: payload.sub,
        avatarUrl: payload.picture || null,
        emailVerified: true,
        status: 'pending',
        needsOnboarding: true,
        lastLoginAt: new Date(),
      });
      isNewUser = true;
    } catch (error) {
      if (error.code === 11000) {
        // Balapan dengan login lain — ambil ulang.
        user = await User.findOne({ $or: [{ googleId: payload.sub }, { email }] });
      }
      if (!user) throw error;
    }
  } else {
    // Tautkan akun email yang sudah ada ke Google (email sudah terverifikasi).
    if (!user.googleId) user.googleId = payload.sub;
    if (!user.avatarUrl && payload.picture) user.avatarUrl = payload.picture;
    user.emailVerified = true;
    user.lastLoginAt = new Date();
    await user.save();
  }

  assertNotSuspended(user);

  const tokens = await issueSession(user, meta);
  await user.populate('classId', 'name');
  return { user: user.toPublicJSON(), tokens, isNewUser };
}

/** Rotasi token: refresh token lama langsung tidak berlaku. */
async function refreshSession({ refreshToken, meta }) {
  let payload;
  try {
    payload = verifyRefreshToken(refreshToken);
  } catch (error) {
    throw AppError.unauthorized(
      'Refresh token tidak valid atau kedaluwarsa',
      'INVALID_REFRESH_TOKEN',
    );
  }
  if (!payload.sid || !payload.sub) {
    throw AppError.unauthorized('Refresh token tidak valid', 'INVALID_REFRESH_TOKEN');
  }

  const session = await deviceService.findActiveSession(payload.sid, payload.sub);
  if (!session || session.refreshTokenHash !== hashToken(refreshToken)) {
    throw AppError.unauthorized(
      'Sesi tidak ditemukan atau sudah dicabut',
      'SESSION_REVOKED',
    );
  }

  const user = await User.findById(payload.sub);
  if (!user) {
    throw AppError.unauthorized('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  }
  assertNotSuspended(user);

  const newRefreshToken = signRefreshToken({ sub: user._id.toString(), sid: payload.sid });
  session.refreshTokenHash = hashToken(newRefreshToken);
  session.expiresAt = refreshTokenExpiryDate();
  session.lastActiveAt = new Date();
  if (meta?.ip) session.ipAddress = meta.ip;
  // Sesi lama yang belum punya device ID diikat saat refresh pertama.
  if (!session.deviceId && meta?.deviceId) session.deviceId = meta.deviceId;
  await session.save();

  const accessToken = signAccessToken({
    sub: user._id.toString(),
    role: user.role,
    status: user.status,
    sid: payload.sid,
  });

  return {
    accessToken,
    refreshToken: newRefreshToken,
    expiresIn: accessTokenExpiresInSeconds(),
  };
}

async function logout({ userId, sessionId, refreshToken }) {
  let targetSessionId = sessionId;

  if (refreshToken) {
    try {
      const payload = verifyRefreshToken(refreshToken);
      targetSessionId = payload.sid || sessionId;
    } catch (error) {
      // Refresh token sudah tidak valid — abaikan, sesi access tetap dicabut.
    }
  }

  if (!targetSessionId) return;
  await deviceService.revokeSession(targetSessionId, userId).catch(() => null);
}

async function logoutAll({ userId }) {
  return deviceService.revokeAllSessions(userId);
}

async function requestPasswordOtp({ email }) {
  const user = await User.findOne({ email }).select('+resetOtp');
  // Respons selalu sama supaya email terdaftar tidak bisa ditebak.
  if (!user) return { debugOtp: null };

  const otp = generateOtp(6);
  user.resetOtp = {
    codeHash: hashOtp(otp),
    expiresAt: new Date(Date.now() + env.OTP_TTL_MINUTES * 60 * 1000),
    attempts: 0,
  };
  await user.save();

  await sendMail({
    to: user.email,
    subject: 'Kode OTP Reset Password SmartAbsen',
    text: `Kode OTP kamu: ${otp}\nBerlaku ${env.OTP_TTL_MINUTES} menit. Jangan bagikan ke siapa pun.`,
    html: `<p>Halo <b>${user.name}</b>,</p>
<p>Kode OTP untuk reset password SmartAbsen kamu:</p>
<h2 style="letter-spacing:6px">${otp}</h2>
<p>Berlaku selama ${env.OTP_TTL_MINUTES} menit. Jangan bagikan kode ini kepada siapa pun.</p>`,
  });

  const debugOtp = env.OTP_DEBUG === 'true' && env.NODE_ENV !== 'production' ? otp : null;
  return { debugOtp };
}

async function verifyPasswordOtp({ email, otp }) {
  const user = await User.findOne({ email }).select('+resetOtp');
  if (!user || !user.resetOtp?.codeHash || !user.resetOtp?.expiresAt) {
    throw AppError.badRequest('Kode OTP tidak valid atau sudah kedaluwarsa', 'OTP_INVALID');
  }

  if (user.resetOtp.expiresAt.getTime() < Date.now()) {
    user.resetOtp = {};
    await user.save();
    throw AppError.badRequest('Kode OTP sudah kedaluwarsa', 'OTP_EXPIRED');
  }

  if (user.resetOtp.attempts >= env.OTP_MAX_ATTEMPTS) {
    user.resetOtp = {};
    await user.save();
    throw AppError.tooManyRequests(
      'Terlalu banyak percobaan. Silakan minta kode OTP baru.',
      'OTP_MAX_ATTEMPTS',
    );
  }

  if (!timingSafeEqualHex(user.resetOtp.codeHash, hashOtp(otp))) {
    user.resetOtp.attempts += 1;
    await user.save();
    throw AppError.badRequest('Kode OTP salah', 'OTP_INVALID');
  }

  user.resetOtp = {};
  await user.save();

  // Token singkat khusus reset password (bukan access token biasa).
  const resetToken = signAccessToken({
    sub: user._id.toString(),
    purpose: 'password_reset',
  });
  return { resetToken };
}

async function resetPassword({ resetToken, newPassword }) {
  // Token reset ditandatangani dengan secret access token + purpose khusus.
  let payload;
  try {
    payload = verifyAccessToken(resetToken);
  } catch (error) {
    throw AppError.unauthorized(
      'Token reset tidak valid atau kedaluwarsa',
      'INVALID_RESET_TOKEN',
    );
  }

  if (payload.purpose !== 'password_reset') {
    throw AppError.unauthorized('Token reset tidak valid', 'INVALID_RESET_TOKEN');
  }

  const user = await User.findById(payload.sub).select('+passwordHash');
  if (!user) {
    throw AppError.unauthorized('Pengguna tidak ditemukan', 'USER_NOT_FOUND');
  }

  user.passwordHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
  user.resetOtp = {};
  await user.save();

  // Semua sesi lama dicabut setelah password berubah.
  await deviceService.revokeAllSessions(user._id);
  return { success: true };
}

module.exports = {
  register,
  loginWithEmail,
  loginWithGoogle,
  refreshSession,
  logout,
  logoutAll,
  requestPasswordOtp,
  verifyPasswordOtp,
  resetPassword,
};
