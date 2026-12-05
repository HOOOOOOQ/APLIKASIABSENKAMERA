'use strict';

const { z } = require('zod');
const { SELF_REGISTER_ROLES, TEACHER_ROLES } = require('../../constants/roles');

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
    const isTeacher = TEACHER_ROLES.includes(data.requestedRole) || data.requestedRole === 'staf_tu';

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

module.exports = { onboardingSchema };
