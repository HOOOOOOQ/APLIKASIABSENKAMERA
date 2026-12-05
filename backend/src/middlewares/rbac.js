'use strict';

const AppError = require('../utils/AppError');
const roleService = require('../modules/roles/role.service');

/** Hanya role tertentu yang boleh mengakses endpoint. */
function requireRoles(...roles) {
  return (req, res, next) => {
    const user = req.user;
    if (!user) {
      return next(AppError.unauthorized('Token tidak ditemukan', 'NO_TOKEN'));
    }
    if (!roles.includes(user.role)) {
      return next(AppError.forbidden('Akses ditolak untuk peran ini', 'FORBIDDEN'));
    }
    return next();
  };
}

/** Semua permission yang disebut wajib dimiliki (AND). */
function requirePermissions(...permissions) {
  return async (req, res, next) => {
    try {
      const user = req.user;
      if (!user) {
        return next(AppError.unauthorized('Token tidak ditemukan', 'NO_TOKEN'));
      }
      if (user.status !== 'active') {
        return next(AppError.forbidden('Akun belum aktif', 'ACCOUNT_NOT_ACTIVE'));
      }

      const granted = await roleService.getPermissions(user.role);
      const allowed = permissions.every(
        (permission) => granted.includes('*') || granted.includes(permission),
      );
      if (!allowed) {
        return next(AppError.forbidden('Kamu tidak punya akses ke fitur ini', 'FORBIDDEN'));
      }
      return next();
    } catch (error) {
      return next(error);
    }
  };
}

/** Cukup salah satu permission (OR). */
function requireAnyPermission(...permissions) {
  return async (req, res, next) => {
    try {
      const user = req.user;
      if (!user) {
        return next(AppError.unauthorized('Token tidak ditemukan', 'NO_TOKEN'));
      }
      if (user.status !== 'active') {
        return next(AppError.forbidden('Akun belum aktif', 'ACCOUNT_NOT_ACTIVE'));
      }

      const granted = await roleService.getPermissions(user.role);
      const allowed = permissions.some(
        (permission) => granted.includes('*') || granted.includes(permission),
      );
      if (!allowed) {
        return next(AppError.forbidden('Kamu tidak punya akses ke fitur ini', 'FORBIDDEN'));
      }
      return next();
    } catch (error) {
      return next(error);
    }
  };
}

module.exports = { requireRoles, requirePermissions, requireAnyPermission };
