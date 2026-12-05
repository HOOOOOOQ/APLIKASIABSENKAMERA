'use strict';

const { z } = require('zod');
const { ROLES, ACCOUNT_STATUSES, SELF_REGISTER_ROLES, TEACHER_ROLES } = require('../../constants/roles');

const digits = (label) =>
  z
    .string({ required_error: `${label} wajib diisi` })
    .trim()
    .regex(/^[0-9]{5,20}$/, `${label} harus 5-20 digit angka`);

const phone = z
  .string({ required_error: 'Nomor HP wajib diisi' })
  .trim()
  .regex(/^\+?[0-9]{9,15}$/, 'Nomor HP tidak valid');

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Format ID tidak valid');

const dateString = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Format tanggal harus YYYY-MM-DD');

const password = z
  .string({ required_error: 'Kata sandi wajib diisi' })
  .min(8, 'Kata sandi minimal 8 karakter')
  .max(72, 'Kata sandi maksimal 72 karakter')
  .regex(/[A-Za-z]/, 'Kata sandi harus mengandung huruf')
  .regex(/[0-9]/, 'Kata sandi harus mengandung angka');

/** Validasi onboarding dengan aturan berbeda per peran. */
const onboardingSchema = z
  .object({
    requestedRole: z.enum(SELF_REGISTER_ROLES, {
      errorMap: () => ({ message: 'Peran tidak valid' }),
    }),
    nis: digits('NIS').optional().or(z.literal('')),
    nip: digits('NIP').optional().or(z.literal('')),
    classId: objectId.optional().or(z.literal('')),
    phone,
    childNis: digits('NIS anak').optional().or(z.literal('')),
  })
  .superRefine((data, ctx) => {
    const isTeacher =
      TEACHER_ROLES.includes(data.requestedRole) || data.requestedRole === 'staf_tu';

    if (data.requestedRole === 'siswa') {
      if (!data.nis) {
        ctx.addIssue({ code: 'custom', path: ['nis'], message: 'NIS wajib diisi' });
      }
      if (!data.classId) {
        ctx.addIssue({ code: 'custom', path: ['classId'], message: 'Kelas wajib dipilih' });
      }
    } else if (isTeacher) {
      if (!data.nip) {
        ctx.addIssue({ code: 'custom', path: ['nip'], message: 'NIP wajib diisi' });
      }
    } else if (data.requestedRole === 'orang_tua') {
      if (!data.childNis) {
        ctx.addIssue({ code: 'custom', path: ['childNis'], message: 'NIS anak wajib diisi' });
      }
    }
  })
  .transform((data) => ({
    requestedRole: data.requestedRole,
    nis: data.nis || null,
    nip: data.nip || null,
    classId: data.classId || null,
    phone: data.phone,
    childNis: data.childNis || null,
  }));

/** Query daftar user (admin): filter, pencarian, urutan, paginasi. */
const listUsersQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  role: z.enum(ROLES).optional(),
  status: z.enum(ACCOUNT_STATUSES).optional(),
  classId: objectId.optional(),
  search: z.string().trim().max(100).optional(),
  sort: z
    .enum([
      'createdAt',
      '-createdAt',
      'name',
      '-name',
      'email',
      '-email',
      'status',
      '-status',
      'lastLoginAt',
      '-lastLoginAt',
    ])
    .default('-createdAt'),
});

/** Admin mengubah data akun (peran, kelas, NIS/NIP, jabatan). */
const updateUserSchema = z.object({
  name: z.string().trim().min(2, 'Nama minimal 2 karakter').max(120).optional(),
  role: z.enum(ROLES).optional(),
  classId: objectId.nullable().optional(),
  title: z.string().trim().max(120).nullable().optional(),
  nis: digits('NIS').nullable().optional(),
  nip: digits('NIP').nullable().optional(),
});

/** Admin mengubah status akun: approve / reject / suspend / activate. */
const changeStatusSchema = z
  .object({
    action: z.enum(['approve', 'reject', 'suspend', 'activate']),
    reason: z.string().trim().max(300).optional(),
    role: z.enum(ROLES).optional(),
    classId: objectId.nullable().optional(),
    title: z.string().trim().max(120).nullable().optional(),
  })
  .superRefine((data, ctx) => {
    if ((data.action === 'reject' || data.action === 'suspend') && !data.reason) {
      ctx.addIssue({
        code: 'custom',
        path: ['reason'],
        message: 'Alasan wajib diisi untuk penolakan/penangguhan',
      });
    }
  });

/** Edit profil sendiri. */
const updateProfileSchema = z
  .object({
    name: z.string().trim().min(2, 'Nama minimal 2 karakter').max(120).optional(),
    phone: phone.nullable().optional(),
    bio: z.string().trim().max(500).nullable().optional(),
    birthDate: dateString.nullable().optional(),
    address: z.string().trim().max(500).nullable().optional(),
    avatarUrl: z.string().url('URL avatar tidak valid').max(500).nullable().optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'Tidak ada data yang diubah',
  });

/** Ganti kata sandi sendiri. */
const changePasswordSchema = z.object({
  // Akun yang dibuat lewat Google belum punya password, jadi boleh kosong.
  currentPassword: z.string().max(72).optional().default(''),
  newPassword: password,
});

module.exports = {
  onboardingSchema,
  listUsersQuerySchema,
  updateUserSchema,
  changeStatusSchema,
  updateProfileSchema,
  changePasswordSchema,
};
