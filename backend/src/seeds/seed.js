'use strict';

/**
 * Seed data awal:
 *   - Kelas & mata pelajaran contoh
 *   - Matriks role → permission (RBAC) dan pengaturan sekolah
 *   - Super admin (dari env SUPER_ADMIN_*)
 *   - Akun demo (siswa aktif & pending) — hanya di development atau bila
 *     SEED_DEMO_PASSWORD diisi.
 *
 * Jalankan: npm run seed
 */
const bcrypt = require('bcryptjs');
const crypto = require('crypto');

const env = require('../config/env');
const logger = require('../config/logger');
const { connectDatabase, disconnectDatabase } = require('../config/database');
const User = require('../modules/users/user.model');
const Class = require('../modules/classes/class.model');
const Subject = require('../modules/subjects/subject.model');
const Setting = require('../modules/settings/setting.model');
const roleService = require('../modules/roles/role.service');

const SAMPLE_CLASSES = [
  { name: 'X IPA 1', level: 'X', major: 'IPA' },
  { name: 'X IPA 2', level: 'X', major: 'IPA' },
  { name: 'X IPS 1', level: 'X', major: 'IPS' },
  { name: 'XI IPA 1', level: 'XI', major: 'IPA' },
  { name: 'XI IPS 1', level: 'XI', major: 'IPS' },
  { name: 'XII IPA 1', level: 'XII', major: 'IPA' },
  { name: 'XII IPS 1', level: 'XII', major: 'IPS' },
];

const SAMPLE_SUBJECTS = [
  { code: 'MTK', name: 'Matematika' },
  { code: 'BIN', name: 'Bahasa Indonesia' },
  { code: 'BIG', name: 'Bahasa Inggris' },
  { code: 'FIS', name: 'Fisika' },
  { code: 'KIM', name: 'Kimia' },
  { code: 'BIO', name: 'Biologi' },
  { code: 'SEJ', name: 'Sejarah' },
  { code: 'PKN', name: 'Pendidikan Kewarganegaraan' },
  { code: 'PJOK', name: 'Pendidikan Jasmani' },
  { code: 'TIK', name: 'Informatika' },
];

function randomPassword() {
  return `Sa-${crypto.randomBytes(6).toString('base64url')}9`;
}

async function upsertUser({ email, name, password, role, status, extra = {} }) {
  const existing = await User.findOne({ email });
  if (existing) {
    logger.info(`Pengguna sudah ada: ${email}`);
    return { user: existing, created: false };
  }
  const user = await User.create({
    name,
    email,
    passwordHash: await bcrypt.hash(password, 12),
    role,
    status,
    needsOnboarding: false,
    emailVerified: true,
    ...extra,
  });
  logger.info(`Pengguna dibuat: ${email} (${role}/${status})`);
  return { user, created: true };
}

async function run() {
  await connectDatabase();

  // 1. Kelas contoh
  let createdClasses = 0;
  for (const item of SAMPLE_CLASSES) {
    const result = await Class.updateOne(
      { name: item.name },
      { $setOnInsert: { ...item, academicYear: '2026/2027', isActive: true } },
      { upsert: true },
    );
    if (result.upsertedCount > 0) createdClasses += 1;
  }
  logger.info(`Kelas: ${createdClasses} dibuat, ${SAMPLE_CLASSES.length - createdClasses} sudah ada`);

  // 1b. Mata pelajaran contoh
  let createdSubjects = 0;
  for (const item of SAMPLE_SUBJECTS) {
    const result = await Subject.updateOne(
      { code: item.code },
      { $setOnInsert: { ...item, isActive: true } },
      { upsert: true },
    );
    if (result.upsertedCount > 0) createdSubjects += 1;
  }
  logger.info(
    `Mata pelajaran: ${createdSubjects} dibuat, ${SAMPLE_SUBJECTS.length - createdSubjects} sudah ada`,
  );

  // 1c. Matriks role → permission (dasar RBAC)
  const roles = await roleService.seedRoles();
  logger.info(`Role: ${roles.created} dibuat, ${roles.updated} diperbarui`);

  // 1d. Pengaturan sekolah (dokumen tunggal)
  await Setting.updateOne({ key: 'school' }, { $setOnInsert: { key: 'school' } }, { upsert: true });
  logger.info('Pengaturan sekolah siap');

  // 2. Super admin
  const adminPassword = env.SUPER_ADMIN_PASSWORD || randomPassword();
  const admin = await upsertUser({
    email: env.SUPER_ADMIN_EMAIL,
    name: env.SUPER_ADMIN_NAME,
    password: adminPassword,
    role: 'super_admin',
    status: 'active',
  });

  // 3. Akun demo
  const demoPassword = env.SEED_DEMO_PASSWORD || (env.NODE_ENV === 'development' ? 'SmartAbsen123!' : '');
  let demoCreated = 0;
  if (demoPassword) {
    const firstClass = await Class.findOne({ name: 'X IPA 1' });
    const demoUsers = [
      {
        email: 'siswa@smartabsen.sch.id',
        name: 'Budi Santoso',
        role: 'siswa',
        status: 'active',
        extra: { nis: '2201001', classId: firstClass?._id ?? null },
      },
      {
        email: 'calon@smartabsen.sch.id',
        name: 'Siti Aminah',
        role: 'siswa',
        status: 'pending',
        extra: { nis: '2201002', classId: firstClass?._id ?? null, requestedRole: 'siswa' },
      },
    ];
    for (const demo of demoUsers) {
      const result = await upsertUser({ ...demo, password: demoPassword });
      if (result.created) demoCreated += 1;
    }
  }

  // Ringkasan kredensial (hanya dicetak ke terminal, tidak disimpan).
  console.log('\n================ KREDENSIAL SEED ================');
  console.log(`Super Admin : ${env.SUPER_ADMIN_EMAIL}`);
  console.log(`Password    : ${admin.created ? adminPassword : '(tidak diubah — sudah ada di DB)'}`);
  if (demoPassword) {
    console.log('-------------------------------------------------');
    console.log('Siswa aktif : siswa@smartabsen.sch.id');
    console.log('Siswa pending: calon@smartabsen.sch.id');
    console.log(`Password    : ${demoPassword}`);
  }
  console.log('=================================================\n');

  await disconnectDatabase();
}

run().catch(async (error) => {
  logger.error('Seed gagal:', error);
  await disconnectDatabase().catch(() => null);
  process.exit(1);
});
