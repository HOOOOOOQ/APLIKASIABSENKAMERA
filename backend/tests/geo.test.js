'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const {
  haversineMeters,
  isValidCoordinate,
  isGeofenceConfigured,
  distanceToGeofence,
  isInsideGeofence,
} = require('../src/utils/geo');

const SCHOOL = { latitude: -6.2, longitude: 106.8, radiusMeters: 150 };

test('haversine: titik yang sama berjarak 0', () => {
  assert.equal(haversineMeters(-6.2, 106.8, -6.2, 106.8), 0);
});

test('haversine: Jakarta–Bandung sekitar 120 km', () => {
  const distance = haversineMeters(-6.2088, 106.8456, -6.9175, 107.6191);
  assert.ok(distance > 115_000 && distance < 125_000, `jarak ${distance}`);
});

test('haversine: simetris', () => {
  const a = haversineMeters(-6.2, 106.8, -6.21, 106.81);
  const b = haversineMeters(-6.21, 106.81, -6.2, 106.8);
  assert.equal(a, b);
});

test('haversine: 100 m ke utara ≈ 100 m', () => {
  // 1 derajat lintang ≈ 111,32 km
  const distance = haversineMeters(0, 0, 0.0008993, 0);
  assert.ok(Math.abs(distance - 100) < 1, `jarak ${distance}`);
});

test('haversine: koordinat tidak valid melempar', () => {
  assert.throws(() => haversineMeters(91, 0, 0, 0), TypeError);
  assert.throws(() => haversineMeters(0, 181, 0, 0), TypeError);
  assert.throws(() => haversineMeters(Number.NaN, 0, 0, 0), TypeError);
});

test('isValidCoordinate: batas rentang', () => {
  assert.equal(isValidCoordinate(-90, -180), true);
  assert.equal(isValidCoordinate(90, 180), true);
  assert.equal(isValidCoordinate(90.1, 0), false);
  assert.equal(isValidCoordinate(0, -180.1), false);
  assert.equal(isValidCoordinate('1', 0), false);
  assert.equal(isValidCoordinate(null, null), false);
});

test('geofence (0, 0) dianggap belum diatur', () => {
  assert.equal(isGeofenceConfigured({ latitude: 0, longitude: 0, radiusMeters: 150 }), false);
  assert.equal(isGeofenceConfigured(null), false);
  assert.equal(isGeofenceConfigured(SCHOOL), true);
  assert.equal(distanceToGeofence({ latitude: -6.2, longitude: 106.8 }, { latitude: 0, longitude: 0 }), null);
});

test('distanceToGeofence & isInsideGeofence', () => {
  const inside = { latitude: -6.2005, longitude: 106.8005 };
  const outside = { latitude: -6.21, longitude: 106.81 };
  assert.ok(distanceToGeofence(inside, SCHOOL) < 150);
  assert.equal(isInsideGeofence(inside, SCHOOL), true);

  const far = distanceToGeofence(outside, SCHOOL);
  assert.ok(far > 150, `jarak ${far}`);
  assert.equal(isInsideGeofence(outside, SCHOOL), false);
});

test('isInsideGeofence: tepat di batas radius dihitung di dalam', () => {
  // 150 m tepat ke utara dari titik sekolah
  const boundary = { latitude: -6.2 + 150 / 111_320, longitude: 106.8 };
  assert.equal(isInsideGeofence(boundary, SCHOOL), true);
  const beyond = { latitude: -6.2 + 151 / 111_320, longitude: 106.8 };
  assert.equal(isInsideGeofence(beyond, SCHOOL), false);
});
