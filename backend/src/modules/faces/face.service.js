'use strict';

const path = require('path');
const jpeg = require('jpeg-js');
const tf = require('@tensorflow/tfjs');
const wasm = require('@tensorflow/tfjs-backend-wasm');
const faceapi = require('@vladmandic/face-api/dist/face-api.node-wasm.js');

const env = require('../../config/env');
const AppError = require('../../utils/AppError');
const logger = require('../../config/logger');
const FaceProfile = require('./face.model');
const User = require('../users/user.model');

const MODEL_DIR = path.join(
  path.dirname(require.resolve('@vladmandic/face-api/package.json')),
  'model',
);
const WASM_DIR = `${path.join(
  path.dirname(require.resolve('@tensorflow/tfjs-backend-wasm/package.json')),
  'dist',
)}${path.sep}`;

const DESCRIPTOR_LENGTH = 128;
const MAX_IMAGE_BYTES = 1.5 * 1024 * 1024;
const MAX_IMAGE_SIDE = 2048;
const MIN_ENROLL_SAMPLES = 3;
const MAX_ENROLL_SAMPLES = 5;
// Jarak maksimum antar-sampel saat pendaftaran: semua foto harus saling cocok
// pada ambang yang sama dengan verifikasi absen, sehingga satu akun tidak bisa
// didaftarkan dengan wajah dua orang berbeda.
const ENROLL_CONSISTENCY_MAX_DISTANCE = env.FACE_MATCH_MAX_DISTANCE;
const DETECTOR_INPUT_SIZE = 512;
const DETECTOR_SCORE_THRESHOLD = 0.5;

let readyPromise = null;

/** Memuat model sekali saja (lazy) dan memilih backend WASM (tanpa native lib). */
async function ensureReady() {
  if (!readyPromise) {
    readyPromise = (async () => {
      wasm.setWasmPaths(WASM_DIR);
      let backend = 'wasm';
      const ok = await tf.setBackend('wasm');
      if (!ok) {
        backend = 'cpu';
        await tf.setBackend('cpu');
      }
      await tf.ready();
      await Promise.all([
        faceapi.nets.tinyFaceDetector.loadFromDisk(MODEL_DIR),
        faceapi.nets.faceLandmark68Net.loadFromDisk(MODEL_DIR),
        faceapi.nets.faceRecognitionNet.loadFromDisk(MODEL_DIR),
      ]);
      logger.info(`Model wajah siap (backend ${backend})`);
    })().catch((error) => {
      readyPromise = null;
      throw error;
    });
  }
  return readyPromise;
}

/** Decode JPEG → RGB mentah. Foto tidak pernah disimpan ke disk. */
function decodeJpeg(buffer) {
  if (!Buffer.isBuffer(buffer) || buffer.length < 4) {
    throw AppError.badRequest('Foto tidak valid', 'INVALID_IMAGE');
  }
  if (buffer.length > MAX_IMAGE_BYTES) {
    throw AppError.badRequest('Ukuran foto melebihi batas 1,5 MB', 'IMAGE_TOO_LARGE');
  }
  if (buffer[0] !== 0xff || buffer[1] !== 0xd8) {
    throw AppError.badRequest('Format foto harus JPEG', 'INVALID_IMAGE');
  }

  let raw;
  try {
    raw = jpeg.decode(buffer, {
      useTArray: true,
      maxMemoryUsageInMB: 128,
      maxResolutionInMP: 16,
    });
  } catch (error) {
    throw AppError.badRequest('Foto tidak dapat dibaca', 'INVALID_IMAGE');
  }
  if (!raw || !raw.width || !raw.height) {
    throw AppError.badRequest('Foto tidak dapat dibaca', 'INVALID_IMAGE');
  }
  if (raw.width > MAX_IMAGE_SIDE || raw.height > MAX_IMAGE_SIDE) {
    throw AppError.badRequest('Resolusi foto terlalu besar', 'IMAGE_TOO_LARGE');
  }

  const rgb = new Uint8Array(raw.width * raw.height * 3);
  for (let i = 0, j = 0; i < raw.data.length; i += 4, j += 3) {
    rgb[j] = raw.data[i];
    rgb[j + 1] = raw.data[i + 1];
    rgb[j + 2] = raw.data[i + 2];
  }
  return { width: raw.width, height: raw.height, data: rgb };
}

/** Menambah border berwarna rata-rata supaya wajah yang terlalu rapat tetap terdeteksi. */
function padImage(image, ratio) {
  const padX = Math.round(image.width * ratio);
  const padY = Math.round(image.height * ratio);
  const width = image.width + padX * 2;
  const height = image.height + padY * 2;
  const data = new Uint8Array(width * height * 3);

  let r = 0;
  let g = 0;
  let b = 0;
  const pixels = image.width * image.height;
  for (let i = 0; i < image.data.length; i += 3) {
    r += image.data[i];
    g += image.data[i + 1];
    b += image.data[i + 2];
  }
  r = Math.round(r / pixels);
  g = Math.round(g / pixels);
  b = Math.round(b / pixels);
  for (let i = 0; i < data.length; i += 3) {
    data[i] = r;
    data[i + 1] = g;
    data[i + 2] = b;
  }

  for (let y = 0; y < image.height; y += 1) {
    const sourceStart = y * image.width * 3;
    const targetStart = ((y + padY) * width + padX) * 3;
    data.set(image.data.subarray(sourceStart, sourceStart + image.width * 3), targetStart);
  }
  return { width, height, data };
}

/** Deteksi wajah + landmark + descriptor (128 angka) untuk setiap wajah. */
async function detectFaces(image) {
  const input = tf.tensor4d(image.data, [1, image.height, image.width, 3]);
  try {
    return await faceapi
      .detectAllFaces(
        input,
        new faceapi.TinyFaceDetectorOptions({
          inputSize: DETECTOR_INPUT_SIZE,
          scoreThreshold: DETECTOR_SCORE_THRESHOLD,
        }),
      )
      .withFaceLandmarks()
      .withFaceDescriptors();
  } finally {
    input.dispose();
  }
}

/**
 * Mengambil descriptor dari satu foto berisi tepat satu wajah.
 * Melempar AppError: INVALID_IMAGE, IMAGE_TOO_LARGE, FACE_NOT_DETECTED,
 * MULTIPLE_FACES.
 */
async function extractDescriptor(buffer) {
  await ensureReady();
  const image = decodeJpeg(buffer);

  let results = await detectFaces(image);
  if (results.length === 0) {
    results = await detectFaces(padImage(image, 0.35));
  }
  if (results.length === 0) {
    throw AppError.badRequest(
      'Wajah tidak terdeteksi. Pastikan wajah terlihat jelas dan menghadap kamera.',
      'FACE_NOT_DETECTED',
    );
  }
  if (results.length > 1) {
    throw AppError.badRequest(
      'Pastikan hanya ada satu wajah pada foto.',
      'MULTIPLE_FACES',
    );
  }

  const [face] = results;
  const box = face.detection.box;
  return {
    descriptor: Array.from(face.descriptor),
    score: face.detection.score,
    box: { x: box.x, y: box.y, width: box.width, height: box.height },
    image: { width: image.width, height: image.height },
  };
}

/** Jarak Euclidean antara dua descriptor. */
function euclideanDistance(a, b) {
  if (!Array.isArray(a) || !Array.isArray(b) || a.length !== b.length) {
    throw new TypeError('Descriptor tidak comparable');
  }
  let sum = 0;
  for (let i = 0; i < a.length; i += 1) {
    const diff = a[i] - b[i];
    sum += diff * diff;
  }
  return Math.sqrt(sum);
}

/** Jarak terdekat dari probe ke salah satu descriptor yang terdaftar. */
function bestDistance(probe, enrolled) {
  if (!Array.isArray(enrolled) || enrolled.length === 0) {
    throw AppError.badRequest('Wajah belum didaftarkan', 'FACE_NOT_REGISTERED');
  }
  let best = Infinity;
  for (const candidate of enrolled) {
    best = Math.min(best, euclideanDistance(probe, candidate));
  }
  return best;
}

/** Membandingkan descriptor hasil foto dengan descriptor yang terdaftar. */
function matchDescriptor(probe, enrolled, threshold = env.FACE_MATCH_MAX_DISTANCE) {
  const distance = bestDistance(probe, enrolled);
  return { matched: distance <= threshold, distance, threshold };
}

/** Verifikasi satu foto terhadap descriptor yang sudah terdaftar. */
async function verifyPhoto(buffer, enrolledDescriptors, threshold) {
  const { descriptor } = await extractDescriptor(buffer);
  return matchDescriptor(descriptor, enrolledDescriptors, threshold);
}

/** Profil wajah lengkap (termasuk descriptor) — hanya untuk pemakaian internal. */
async function getProfile(userId) {
  return FaceProfile.findOne({ userId }).select('+descriptors');
}

/** Status pendaftaran wajah untuk ditampilkan ke klien. */
async function getStatus(userId) {
  const profile = await FaceProfile.findOne({ userId }).select(
    'sampleCount model enrolledAt updatedAt',
  );
  if (!profile) return { registered: false, sampleCount: 0, model: null, enrolledAt: null };
  return profile.toPublicJSON();
}

/**
 * Mendaftarkan (atau mengganti) wajah pengguna dari beberapa foto.
 * Setiap foto harus berisi tepat satu wajah dan antar-sampel harus konsisten.
 */
async function enroll(userId, buffers, { actorId = null } = {}) {
  const photos = (buffers || []).filter(Boolean);
  if (photos.length < MIN_ENROLL_SAMPLES) {
    throw AppError.badRequest(
      `Minimal ${MIN_ENROLL_SAMPLES} foto untuk mendaftarkan wajah`,
      'TOO_FEW_SAMPLES',
    );
  }
  if (photos.length > MAX_ENROLL_SAMPLES) {
    throw AppError.badRequest(
      `Maksimal ${MAX_ENROLL_SAMPLES} foto untuk satu pendaftaran`,
      'TOO_MANY_SAMPLES',
    );
  }

  const descriptors = [];
  for (const [index, buffer] of photos.entries()) {
    try {
      const result = await extractDescriptor(buffer);
      descriptors.push(result.descriptor);
    } catch (error) {
      if (error instanceof AppError) {
        throw new AppError(error.statusCode, `Foto ke-${index + 1}: ${error.message}`, error.code, {
          sample: index + 1,
        });
      }
      throw error;
    }
  }

  let maxPairDistance = 0;
  for (let i = 0; i < descriptors.length; i += 1) {
    for (let j = i + 1; j < descriptors.length; j += 1) {
      maxPairDistance = Math.max(
        maxPairDistance,
        euclideanDistance(descriptors[i], descriptors[j]),
      );
    }
  }
  if (maxPairDistance > ENROLL_CONSISTENCY_MAX_DISTANCE) {
    throw AppError.badRequest(
      'Foto-foto yang dikirim tidak konsisten. Ambil foto wajah yang sama dengan pencahayaan stabil.',
      'ENROLLMENT_INCONSISTENT',
      { maxDistance: Number(maxPairDistance.toFixed(3)) },
    );
  }

  const profile = await FaceProfile.findOneAndUpdate(
    { userId },
    {
      $set: {
        descriptors,
        sampleCount: descriptors.length,
        model: 'face-api-resnet34-128',
        enrolledAt: new Date(),
        updatedBy: actorId,
      },
    },
    { upsert: true, new: true, runValidators: true, setDefaultsOnInsert: true },
  );
  await User.updateOne({ _id: userId }, { $set: { faceRegistered: true } });
  return profile.toPublicJSON();
}

/** Menghapus profil wajah pengguna (wajib daftar ulang sebelum absen). */
async function reset(userId) {
  const result = await FaceProfile.deleteOne({ userId });
  await User.updateOne({ _id: userId }, { $set: { faceRegistered: false } });
  return result.deletedCount > 0;
}

module.exports = {
  DESCRIPTOR_LENGTH,
  MAX_IMAGE_BYTES,
  MIN_ENROLL_SAMPLES,
  MAX_ENROLL_SAMPLES,
  ENROLL_CONSISTENCY_MAX_DISTANCE,
  ensureReady,
  decodeJpeg,
  extractDescriptor,
  euclideanDistance,
  bestDistance,
  matchDescriptor,
  verifyPhoto,
  getProfile,
  getStatus,
  enroll,
  reset,
};
