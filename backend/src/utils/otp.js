'use strict';

const crypto = require('crypto');

/** Menghasilkan kode OTP numerik (default 6 digit) secara kriptografis. */
function generateOtp(length = 6) {
  let otp = '';
  for (let i = 0; i < length; i += 1) {
    otp += crypto.randomInt(0, 10).toString();
  }
  return otp;
}

function hashOtp(otp) {
  return crypto.createHash('sha256').update(String(otp)).digest('hex');
}

/** Perbandingan waktu-tetap untuk hash heksadesimal. */
function timingSafeEqualHex(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  const bufferA = Buffer.from(a, 'hex');
  const bufferB = Buffer.from(b, 'hex');
  if (bufferA.length === 0 || bufferA.length !== bufferB.length) return false;
  return crypto.timingSafeEqual(bufferA, bufferB);
}

module.exports = { generateOtp, hashOtp, timingSafeEqualHex };
