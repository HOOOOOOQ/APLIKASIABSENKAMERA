'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');

const { createApp } = require('../src/app');

const app = createApp();

test('GET /api/v1/health mengembalikan status ok', async () => {
  const res = await request(app).get('/api/v1/health');

  assert.equal(res.status, 200);
  assert.equal(res.body.success, true);
  assert.equal(res.body.data.status, 'ok');
  assert.ok(res.headers['x-content-type-options']);
});

test('endpoint tidak dikenal mengembalikan 404 terstruktur', async () => {
  const res = await request(app).get('/api/v1/tidak-ada');

  assert.equal(res.status, 404);
  assert.equal(res.body.success, false);
  assert.equal(res.body.error.code, 'ENDPOINT_NOT_FOUND');
});

test('register: validasi gagal sebelum menyentuh database', async () => {
  const res = await request(app).post('/api/v1/auth/register').send({
    name: 'A',
    email: 'bukan-email',
    password: '123',
  });

  assert.equal(res.status, 400);
  assert.equal(res.body.error.code, 'VALIDATION_ERROR');
  assert.ok(Array.isArray(res.body.error.details));
  assert.ok(res.body.error.details.length >= 2);
});

test('login: body kosong ditolak', async () => {
  const res = await request(app).post('/api/v1/auth/login').send({});

  assert.equal(res.status, 400);
  assert.equal(res.body.error.code, 'VALIDATION_ERROR');
});

test('verify-otp: OTP harus 6 digit', async () => {
  const res = await request(app).post('/api/v1/auth/verify-otp').send({
    email: 'budi@sekolah.sch.id',
    otp: '12ab',
  });

  assert.equal(res.status, 400);
  assert.equal(res.body.error.code, 'VALIDATION_ERROR');
});

test('endpoint terproteksi menolak request tanpa token', async () => {
  const res = await request(app).get('/api/v1/auth/me');

  assert.equal(res.status, 401);
  assert.equal(res.body.error.code, 'NO_TOKEN');
});

test('endpoint terproteksi menolak token tidak valid', async () => {
  const res = await request(app)
    .get('/api/v1/auth/sessions')
    .set('Authorization', 'Bearer token-palsu');

  assert.equal(res.status, 401);
  assert.equal(res.body.error.code, 'INVALID_TOKEN');
});

test('body JSON rusak ditolak dengan 400', async () => {
  const res = await request(app)
    .post('/api/v1/auth/login')
    .set('Content-Type', 'application/json')
    .send('{"email": ');

  assert.equal(res.status, 400);
  assert.equal(res.body.error.code, 'INVALID_JSON');
});

test('CORS: origin tidak dikenal ditolak', async () => {
  const res = await request(app)
    .get('/api/v1/health')
    .set('Origin', 'https://jahat.example.com');

  assert.equal(res.status, 403);
  assert.equal(res.body.error.code, 'CORS_FORBIDDEN');
});
