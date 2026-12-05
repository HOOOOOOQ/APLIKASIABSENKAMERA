'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const { ROLES, SELF_REGISTER_ROLES, TEACHER_ROLES } = require('../src/constants/roles');
const {
  ALL_PERMISSIONS,
  ROLE_PERMISSIONS,
  CLASS_LEVEL_ADMIN_PERMISSIONS,
  SCHOOL_LEVEL_ADMIN_PERMISSIONS,
} = require('../src/constants/permissions');

// ------------------------------------------------------------------ Parser Dart
//
// Matriks RBAC mobile (lib/features/admin/domain/permissions.dart & enum
// UserRole) adalah cermin dari konstanta backend. Test ini mem-parse file Dart
// tersebut dan membandingkannya dengan backend, sehingga perbedaan tidak bisa
// terjadi diam-diam.

const repoRoot = path.join(__dirname, '..', '..');
const mobileLib = path.join(repoRoot, 'mobile', 'lib');
const inFullRepo = fs.existsSync(path.join(repoRoot, '.github', 'workflows', 'ci.yml'));
const skipParity = !fs.existsSync(mobileLib) && !inFullRepo
  ? 'mobile/lib tidak tersedia (checkout parsial)'
  : false;

function readDart(relativePath) {
  const file = path.join(mobileLib, relativePath);
  assert.ok(fs.existsSync(file), `File mobile tidak ditemukan: ${file}`);
  // Buang komentar supaya identifier di dalam komentar tidak ikut terbaca.
  return fs
    .readFileSync(file, 'utf8')
    .replace(/\/\*[\s\S]*?\*\//g, '')
    .replace(/\/\/.*$/gm, '');
}

/** Isi di dalam kurung kurawal yang dibuka pada `openIndex`. */
function balancedBody(text, openIndex) {
  assert.equal(text[openIndex], '{', 'Parser Dart: posisi kurung kurawal tidak tepat');
  let depth = 0;
  for (let i = openIndex; i < text.length; i += 1) {
    if (text[i] === '{') depth += 1;
    else if (text[i] === '}') {
      depth -= 1;
      if (depth === 0) return text.slice(openIndex + 1, i);
    }
  }
  throw new Error('Parser Dart: kurung kurawal tidak seimbang');
}

function bodyAfter(text, regex, label) {
  const match = text.match(regex);
  assert.ok(match, `Parser Dart: tidak bisa menemukan ${label}`);
  return balancedBody(text, match.index + match[0].length - 1);
}

const userDart = () => readDart('features/auth/domain/entities/user.dart');
const permissionsDart = () => readDart('features/admin/domain/permissions.dart');
const accountSetupDart = () =>
  readDart('features/auth/presentation/pages/account_setup_page.dart');

/** [{ name, value }] dari `enum UserRole { nama('nilai'), ...; }`. */
function parseRoles() {
  const body = userDart().match(/enum\s+UserRole\s*\{([\s\S]*?);/);
  assert.ok(body, 'Parser Dart: enum UserRole tidak ditemukan');
  const roles = [...body[1].matchAll(/(\w+)\(\s*'([^']+)'\s*\)/g)].map(([, name, value]) => ({
    name,
    value,
  }));
  assert.ok(roles.length > 0, 'Parser Dart: enum UserRole kosong');
  return roles;
}

/** Map nama konstanta Dart → id permission (`static const String x = 'a.b';`). */
function parsePermissionConstants() {
  const constants = new Map(
    [...permissionsDart().matchAll(/static const String (\w+) = '([^']+)';/g)].map(
      ([, name, value]) => [name, value],
    ),
  );
  assert.ok(constants.size > 0, 'Parser Dart: konstanta Permission tidak ditemukan');
  return constants;
}

function idsFromSetBody(body, constants, { prefixed }) {
  const names = prefixed
    ? [...body.matchAll(/Permission\.(\w+)/g)].map(([, name]) => name)
    : [...body.matchAll(/\b([A-Za-z_]\w*)\b/g)].map(([, name]) => name);
  return names.map((name) => {
    assert.ok(constants.has(name), `Mobile memakai Permission.${name} yang tidak dikenal`);
    return constants.get(name);
  });
}

function roleValues(body, roles) {
  const byName = new Map(roles.map((role) => [role.name, role.value]));
  return [...body.matchAll(/UserRole\.(\w+)/g)].map(([, name]) => {
    assert.ok(byName.has(name), `Mobile memakai UserRole.${name} yang tidak dikenal`);
    return byName.get(name);
  });
}

function sorted(list) {
  return [...new Set(list)].sort();
}

/** Daftar yang hanya ada di salah satu sisi, untuk pesan error yang jelas. */
function difference(backendList, mobileList) {
  const backend = new Set(backendList);
  const mobile = new Set(mobileList);
  return {
    hanyaBackend: [...backend].filter((item) => !mobile.has(item)).sort(),
    hanyaMobile: [...mobile].filter((item) => !backend.has(item)).sort(),
  };
}

function assertSameList(backendList, mobileList, label) {
  assert.deepEqual(
    difference(backendList, mobileList),
    { hanyaBackend: [], hanyaMobile: [] },
    `${label} berbeda antara backend dan mobile`,
  );
}

// ------------------------------------------------------------------ Test

test('parity RBAC: daftar role backend sama dengan UserRole di mobile', { skip: skipParity }, () => {
  const roles = parseRoles();
  assertSameList(ROLES, roles.map((role) => role.value), 'Daftar role');
});

test('parity RBAC: daftar permission backend sama dengan Permission di mobile', { skip: skipParity }, () => {
  const constants = parsePermissionConstants();
  const all = bodyAfter(
    permissionsDart(),
    /static const Set<String> all = <String>\{/,
    'Permission.all',
  );

  // Semua konstanta harus ikut masuk ke Permission.all, dan tidak boleh ada
  // permission baru yang belum dikenal backend.
  assertSameList(ALL_PERMISSIONS, [...constants.values()], 'Daftar konstanta permission');
  assertSameList(ALL_PERMISSIONS, idsFromSetBody(all, constants, { prefixed: false }), 'Permission.all');
});

test('parity RBAC: matriks role → permission sama', { skip: skipParity }, () => {
  const roles = parseRoles();
  const constants = parsePermissionConstants();
  const matrixBody = bodyAfter(
    permissionsDart(),
    /static const Map<UserRole, Set<String>> _matrix = <UserRole, Set<String>>\{/,
    'RolePermissions._matrix',
  );

  const entries = [
    ...matrixBody.matchAll(/UserRole\.(\w+)\s*:\s*(Permission\.all|<String>\{([\s\S]*?)\})/g),
  ];
  assert.ok(entries.length > 0, 'Parser Dart: entri _matrix tidak ditemukan');

  const byName = new Map(roles.map((role) => [role.name, role.value]));
  const allIds = idsFromSetBody(
    bodyAfter(permissionsDart(), /static const Set<String> all = <String>\{/, 'Permission.all'),
    constants,
    { prefixed: false },
  );

  const mobileMatrix = new Map();
  for (const [, roleName, value, setBody] of entries) {
    assert.ok(byName.has(roleName), `Mobile memakai UserRole.${roleName} yang tidak dikenal`);
    const ids = value === 'Permission.all'
      ? allIds
      : idsFromSetBody(setBody, constants, { prefixed: true });
    mobileMatrix.set(byName.get(roleName), ids);
  }

  assertSameList(ROLES, [...mobileMatrix.keys()], 'Role yang punya entri matriks');

  const mismatches = {};
  for (const role of ROLES) {
    const diff = difference(ROLE_PERMISSIONS[role] ?? [], mobileMatrix.get(role) ?? []);
    if (diff.hanyaBackend.length > 0 || diff.hanyaMobile.length > 0) {
      mismatches[role] = diff;
    }
  }
  assert.deepEqual(mismatches, {}, 'Matriks role → permission berbeda antara backend dan mobile');
});

test('parity RBAC: permission tingkat admin sama', { skip: skipParity }, () => {
  const constants = parsePermissionConstants();
  const dart = permissionsDart();
  const classLevel = bodyAfter(dart, /static const Set<String> classLevel = <String>\{/, 'AdminAccess.classLevel');
  const schoolLevel = bodyAfter(dart, /static const Set<String> schoolLevel = <String>\{/, 'AdminAccess.schoolLevel');

  assertSameList(
    CLASS_LEVEL_ADMIN_PERMISSIONS,
    idsFromSetBody(classLevel, constants, { prefixed: true }),
    'CLASS_LEVEL_ADMIN_PERMISSIONS',
  );
  assertSameList(
    SCHOOL_LEVEL_ADMIN_PERMISSIONS,
    idsFromSetBody(schoolLevel, constants, { prefixed: true }),
    'SCHOOL_LEVEL_ADMIN_PERMISSIONS',
  );
});

test('parity RBAC: role onboarding & role guru sama', { skip: skipParity }, () => {
  const roles = parseRoles();

  const selectable = accountSetupDart().match(/static const _selectableRoles = \[([\s\S]*?)\];/);
  assert.ok(selectable, 'Parser Dart: _selectableRoles tidak ditemukan');
  assertSameList(SELF_REGISTER_ROLES, roleValues(selectable[1], roles), 'SELF_REGISTER_ROLES');

  const teachers = userDart().match(/bool get isTeacher => const \{([\s\S]*?)\}\.contains\(this\);/);
  assert.ok(teachers, 'Parser Dart: UserRole.isTeacher tidak ditemukan');
  assertSameList(TEACHER_ROLES, roleValues(teachers[1], roles), 'TEACHER_ROLES');
});

test('parity RBAC: parser menolak daftar kosong (sanity check)', () => {
  // Menjaga agar test di atas tidak lulus karena parser diam-diam gagal.
  assert.ok(sorted(ROLES).length >= 11, 'Backend harus memiliki minimal 11 role');
  assert.ok(sorted(ALL_PERMISSIONS).length >= 26, 'Backend harus memiliki minimal 26 permission');
});
