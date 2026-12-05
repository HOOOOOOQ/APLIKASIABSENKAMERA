'use strict';

require('./setup');

const test = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const request = require('supertest');

const { createLimiter } = require('../src/middlewares/rateLimit');

test('rate limiter mengembalikan 429 dengan amplop error yang konsisten', async () => {
  const app = express();
  app.use(createLimiter({ windowMs: 60_000, limit: 2, message: 'Terlalu banyak.' }));
  app.get('/ping', (req, res) => res.json({ success: true, data: { pong: true } }));

  await request(app).get('/ping').expect(200);
  await request(app).get('/ping').expect(200);

  const blocked = await request(app).get('/ping');
  assert.equal(blocked.status, 429);
  assert.equal(blocked.body.success, false);
  assert.equal(blocked.body.error.code, 'RATE_LIMITED');
  assert.equal(blocked.body.error.message, 'Terlalu banyak.');
  assert.ok(blocked.headers['ratelimit-limit']);
});

test('skipSuccessfulRequests tidak menghitung request yang berhasil', async () => {
  const app = express();
  app.use(
    createLimiter({
      windowMs: 60_000,
      limit: 1,
      skipSuccessfulRequests: true,
      message: 'Terlalu banyak.',
    }),
  );
  app.get('/ok', (req, res) => res.json({ success: true }));
  app.get('/fail', (req, res) => res.status(401).json({ success: false }));

  // Request yang berhasil tidak dihitung.
  await request(app).get('/ok').expect(200);
  await request(app).get('/ok').expect(200);

  // Request yang gagal dihitung dan langsung diblokir.
  await request(app).get('/fail').expect(401);
  await request(app).get('/fail').expect(429);
});
