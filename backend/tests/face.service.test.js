'use strict';

/**
 * Test layanan wajah. Memakai model asli (@vladmandic/face-api + backend WASM)
 * dan foto contoh dari paket tersebut, sehingga alur deteksi → landmark →
 * descriptor benar-benar diuji.
 */
require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');

const faceService = require('../src/modules/faces/face.service');
const { demoFile, faceCrop, blankJpeg } = require('./helpers/faceFixtures');

const vector = (values) => values;

test('euclideanDistance: perhitungan dasar', () => {
  assert.equal(faceService.euclideanDistance(vector([0, 0]), vector([3, 4])), 5);
  assert.equal(faceService.euclideanDistance(vector([1, 2, 3]), vector([1, 2, 3])), 0);
  assert.throws(() => faceService.euclideanDistance([1, 2], [1]), TypeError);
  assert.throws(() => faceService.euclideanDistance(null, [1]), TypeError);
});

test('bestDistance: memilih descriptor terdekat', () => {
  const probe = [0, 0];
  assert.equal(faceService.bestDistance(probe, [[3, 4], [0, 1], [10, 10]]), 1);
  assert.throws(
    () => faceService.bestDistance(probe, []),
    (error) => error.code === 'FACE_NOT_REGISTERED',
  );
});

test('matchDescriptor: ambang batas inklusif', () => {
  const probe = [0, 0];
  const enrolled = [[3, 4]]; // jarak 5
  assert.deepEqual(faceService.matchDescriptor(probe, enrolled, 5), {
    matched: true,
    distance: 5,
    threshold: 5,
  });
  assert.equal(faceService.matchDescriptor(probe, enrolled, 4.9).matched, false);
  // Bawaan mengikuti FACE_MATCH_MAX_DISTANCE (0.4).
  assert.equal(faceService.matchDescriptor(probe, [[0.3, 0]]).matched, true);
  assert.equal(faceService.matchDescriptor(probe, [[0.5, 0]]).matched, false);
});

test('decodeJpeg: menolak input yang bukan JPEG', () => {
  assert.throws(
    () => faceService.decodeJpeg(Buffer.from('bukan gambar')),
    (error) => error.code === 'INVALID_IMAGE',
  );
  assert.throws(
    () => faceService.decodeJpeg(Buffer.alloc(0)),
    (error) => error.code === 'INVALID_IMAGE',
  );
  assert.throws(
    () => faceService.decodeJpeg(null),
    (error) => error.code === 'INVALID_IMAGE',
  );
  assert.throws(
    () => faceService.decodeJpeg(Buffer.concat([Buffer.from([0xff, 0xd8]), Buffer.alloc(2048)])),
    (error) => error.code === 'INVALID_IMAGE',
  );
});

test('decodeJpeg: menolak foto yang terlalu besar', () => {
  const big = Buffer.alloc(faceService.MAX_IMAGE_BYTES + 1);
  big[0] = 0xff;
  big[1] = 0xd8;
  assert.throws(
    () => faceService.decodeJpeg(big),
    (error) => error.code === 'IMAGE_TOO_LARGE',
  );
});

test('decodeJpeg: menghasilkan RGB dengan ukuran yang benar', () => {
  const image = faceService.decodeJpeg(blankJpeg(64));
  assert.equal(image.width, 64);
  assert.equal(image.height, 64);
  assert.equal(image.data.length, 64 * 64 * 3);
});

test('extractDescriptor: foto tanpa wajah', async () => {
  await assert.rejects(
    faceService.extractDescriptor(blankJpeg(256)),
    (error) => error.code === 'FACE_NOT_DETECTED',
  );
});

test('extractDescriptor: foto dengan beberapa wajah', async () => {
  await assert.rejects(
    faceService.extractDescriptor(demoFile('sample3.jpg')),
    (error) => error.code === 'MULTIPLE_FACES',
  );
});

test('extractDescriptor: foto satu wajah menghasilkan descriptor 128 angka', async () => {
  const result = await faceService.extractDescriptor(faceCrop('sample2Right'));
  assert.equal(result.descriptor.length, faceService.DESCRIPTOR_LENGTH);
  assert.ok(result.descriptor.every((value) => Number.isFinite(value)));
  assert.ok(result.score >= 0.5);
  assert.ok(result.box.width > 0 && result.box.height > 0);
  assert.equal(result.image.width, 512);
});

test('verifyPhoto: wajah yang sama cocok, orang berbeda tidak', async () => {
  const enrolled = await faceService.extractDescriptor(faceCrop('sample2Right', 1.6));
  const samePerson = await faceService.verifyPhoto(
    faceCrop('sample2Right', 2.0),
    [enrolled.descriptor],
  );
  assert.equal(samePerson.matched, true);
  assert.ok(samePerson.distance < 0.3, `jarak ${samePerson.distance}`);

  const otherPerson = await faceService.verifyPhoto(
    faceCrop('sample3Left', 1.8),
    [enrolled.descriptor],
  );
  assert.equal(otherPerson.matched, false);
  assert.ok(otherPerson.distance > 0.4, `jarak ${otherPerson.distance}`);
});

test('verifyPhoto: menolak foto yang tidak valid sebelum membandingkan', async () => {
  await assert.rejects(
    faceService.verifyPhoto(Buffer.from('bukan gambar'), [[0.1, 0.2]]),
    (error) => error.code === 'INVALID_IMAGE',
  );
});
