'use strict';

const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const env = require('../config/env');

const DURATION_UNITS = { s: 1000, m: 60 * 1000, h: 60 * 60 * 1000, d: 24 * 60 * 60 * 1000 };

/** Mengubah "30d" / "15m" / "3600s" menjadi milidetik. Default 30 hari. */
function durationToMs(value, fallbackMs = 30 * 24 * 60 * 60 * 1000) {
  const match = /^(\d+)([smhd])$/.exec(String(value || '').trim());
  if (!match) return fallbackMs;
  return Number(match[1]) * DURATION_UNITS[match[2]];
}

function signAccessToken(payload) {
  return jwt.sign(payload, env.JWT_ACCESS_SECRET, { expiresIn: env.JWT_ACCESS_EXPIRES_IN });
}

function signRefreshToken(payload) {
  // jti membuat setiap refresh token unik, sehingga rotasi token benar-benar
  // mengubah nilai token walau payload dan detik pembuatan sama.
  return jwt.sign(
    { ...payload, jti: crypto.randomUUID() },
    env.JWT_REFRESH_SECRET,
    { expiresIn: env.JWT_REFRESH_EXPIRES_IN },
  );
}

function verifyAccessToken(token) {
  return jwt.verify(token, env.JWT_ACCESS_SECRET);
}

function verifyRefreshToken(token) {
  return jwt.verify(token, env.JWT_REFRESH_SECRET);
}

/** Token disimpan dalam bentuk hash SHA-256 (tidak pernah plaintext di DB). */
function hashToken(token) {
  return crypto.createHash('sha256').update(String(token)).digest('hex');
}

function accessTokenExpiresInSeconds() {
  return Math.floor(durationToMs(env.JWT_ACCESS_EXPIRES_IN, 15 * 60 * 1000) / 1000);
}

function refreshTokenExpiryDate() {
  return new Date(Date.now() + durationToMs(env.JWT_REFRESH_EXPIRES_IN));
}

module.exports = {
  durationToMs,
  signAccessToken,
  signRefreshToken,
  verifyAccessToken,
  verifyRefreshToken,
  hashToken,
  accessTokenExpiresInSeconds,
  refreshTokenExpiryDate,
};
