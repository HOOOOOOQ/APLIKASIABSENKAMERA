'use strict';

const env = require('../config/env');

const TIME_PATTERN = /^([01]\d|2[0-3]):([0-5]\d)$/;

/** "HH:mm" → jumlah menit sejak tengah malam. */
function parseTimeToMinutes(value) {
  const match = TIME_PATTERN.exec(String(value ?? ''));
  if (!match) throw new TypeError(`Format jam tidak valid: ${value}`);
  return Number(match[1]) * 60 + Number(match[2]);
}

/** Waktu sekolah (tanggal + jam) dari timestamp UTC according to zona waktu. */
function schoolNow(now = new Date(), timeZone = env.SCHOOL_TIMEZONE) {
  const formatter = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  });
  const parts = {};
  for (const part of formatter.formatToParts(now)) {
    if (part.type !== 'literal') parts[part.type] = part.value;
  }
  const hour = Number(parts.hour) % 24; // beberapa runtime menulis "24" untuk tengah malam
  const minute = Number(parts.minute);
  return {
    date: `${parts.year}-${parts.month}-${parts.day}`,
    time: `${String(hour).padStart(2, '0')}:${String(minute).padStart(2, '0')}`,
    minutes: hour * 60 + minute,
    timeZone,
  };
}

/** Apakah `minutes` berada di antara `start` dan `end` (inklusif)? */
function isWithinWindow(minutes, start, end) {
  return minutes >= parseTimeToMinutes(start) && minutes <= parseTimeToMinutes(end);
}

/** Status absensi masuk: terlambat bila melewati `lateAfter`. */
function resolveCheckInStatus(minutes, attendance) {
  return minutes > parseTimeToMinutes(attendance.lateAfter) ? 'terlambat' : 'hadir';
}

/**
 * Fase hari absensi menurut jam sekolah:
 *   before_check_in → check_in_open → between → check_out_open → after_check_out
 */
function attendancePhase(minutes, attendance) {
  if (minutes < parseTimeToMinutes(attendance.checkInStart)) return 'before_check_in';
  if (minutes <= parseTimeToMinutes(attendance.checkInEnd)) return 'check_in_open';
  if (minutes < parseTimeToMinutes(attendance.checkOutStart)) return 'between';
  if (minutes <= parseTimeToMinutes(attendance.checkOutEnd)) return 'check_out_open';
  return 'after_check_out';
}

module.exports = {
  parseTimeToMinutes,
  schoolNow,
  isWithinWindow,
  resolveCheckInStatus,
  attendancePhase,
};
