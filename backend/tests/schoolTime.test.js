'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  parseTimeToMinutes,
  schoolNow,
  isWithinWindow,
  resolveCheckInStatus,
  attendancePhase,
} = require('../src/utils/schoolTime');

const WINDOW = {
  checkInStart: '06:00',
  checkInEnd: '08:00',
  lateAfter: '07:15',
  checkOutStart: '14:00',
  checkOutEnd: '16:00',
};

test('parseTimeToMinutes', () => {
  assert.equal(parseTimeToMinutes('00:00'), 0);
  assert.equal(parseTimeToMinutes('06:30'), 390);
  assert.equal(parseTimeToMinutes('23:59'), 1439);
  assert.throws(() => parseTimeToMinutes('24:00'), TypeError);
  assert.throws(() => parseTimeToMinutes('7:00'), TypeError);
  assert.throws(() => parseTimeToMinutes('abc'), TypeError);
  assert.throws(() => parseTimeToMinutes(undefined), TypeError);
});

test('schoolNow: memakai zona waktu sekolah (WIB = UTC+7)', () => {
  const now = schoolNow(new Date('2026-12-05T22:30:00Z'), 'Asia/Jakarta');
  assert.equal(now.date, '2026-12-06');
  assert.equal(now.time, '05:30');
  assert.equal(now.minutes, 330);
  assert.equal(now.timeZone, 'Asia/Jakarta');
});

test('schoolNow: tengah malam di zona waktu sekolah', () => {
  const now = schoolNow(new Date('2026-12-05T17:00:00Z'), 'Asia/Jakarta');
  assert.equal(now.date, '2026-12-06');
  assert.equal(now.time, '00:00');
  assert.equal(now.minutes, 0);
});

test('schoolNow: zona waktu lain (UTC & WITA)', () => {
  const utc = schoolNow(new Date('2026-12-05T22:30:00Z'), 'UTC');
  assert.equal(utc.date, '2026-12-05');
  assert.equal(utc.time, '22:30');

  const wita = schoolNow(new Date('2026-12-05T22:30:00Z'), 'Asia/Makassar');
  assert.equal(wita.date, '2026-12-06');
  assert.equal(wita.time, '06:30');
});

test('isWithinWindow: batas inklusif', () => {
  assert.equal(isWithinWindow(360, '06:00', '08:00'), true);
  assert.equal(isWithinWindow(480, '06:00', '08:00'), true);
  assert.equal(isWithinWindow(359, '06:00', '08:00'), false);
  assert.equal(isWithinWindow(481, '06:00', '08:00'), false);
});

test('resolveCheckInStatus: terlambat setelah lateAfter', () => {
  assert.equal(resolveCheckInStatus(360, WINDOW), 'hadir');
  assert.equal(resolveCheckInStatus(435, WINDOW), 'hadir'); // tepat 07:15
  assert.equal(resolveCheckInStatus(436, WINDOW), 'terlambat');
});

test('attendancePhase: urutan fase harian', () => {
  assert.equal(attendancePhase(300, WINDOW), 'before_check_in'); // 05:00
  assert.equal(attendancePhase(360, WINDOW), 'check_in_open'); // 06:00
  assert.equal(attendancePhase(480, WINDOW), 'check_in_open'); // 08:00
  assert.equal(attendancePhase(600, WINDOW), 'between'); // 10:00
  assert.equal(attendancePhase(840, WINDOW), 'check_out_open'); // 14:00
  assert.equal(attendancePhase(960, WINDOW), 'check_out_open'); // 16:00
  assert.equal(attendancePhase(1000, WINDOW), 'after_check_out'); // 16:40
});
