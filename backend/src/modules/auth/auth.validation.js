'use strict';

const { z } = require('zod');

const email = z
  .string({ required_error: 'Email wajib diisi' })
  .trim()
  .toLowerCase()
  .email('Format email tidak valid');

const password = z
  .string({ required_error: 'Kata sandi wajib diisi' })
  .min(8, 'Kata sandi minimal 8 karakter')
  .max(72, 'Kata sandi maksimal 72 karakter')
  .regex(/[A-Za-z]/, 'Kata sandi harus mengandung huruf')
  .regex(/[0-9]/, 'Kata sandi harus mengandung angka');

const registerSchema = z.object({
  name: z
    .string({ required_error: 'Nama wajib diisi' })
    .trim()
    .min(2, 'Nama minimal 2 karakter')
    .max(120, 'Nama maksimal 120 karakter'),
  email,
  password,
});

const loginSchema = z.object({
  email,
  password: z.string({ required_error: 'Kata sandi wajib diisi' }).min(1, 'Kata sandi wajib diisi'),
});

const googleSchema = z.object({
  idToken: z.string({ required_error: 'idToken wajib diisi' }).min(10, 'idToken tidak valid'),
});

const refreshSchema = z.object({
  refreshToken: z
    .string({ required_error: 'refreshToken wajib diisi' })
    .min(10, 'refreshToken tidak valid'),
});

const forgotPasswordSchema = z.object({ email });

const verifyOtpSchema = z.object({
  email,
  otp: z
    .string({ required_error: 'Kode OTP wajib diisi' })
    .regex(/^[0-9]{6}$/, 'Kode OTP harus 6 digit'),
});

const resetPasswordSchema = z.object({
  resetToken: z.string({ required_error: 'resetToken wajib diisi' }).min(10),
  newPassword: password,
});

module.exports = {
  registerSchema,
  loginSchema,
  googleSchema,
  refreshSchema,
  forgotPasswordSchema,
  verifyOtpSchema,
  resetPasswordSchema,
};
