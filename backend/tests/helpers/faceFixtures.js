'use strict';

/**
 * Fixture foto untuk test fitur wajah.
 *
 * Foto diambil dari paket `@vladmandic/face-api` (folder `demo/`, lisensi MIT)
 * yang sudah terpasang di node_modules, sehingga tidak ada foto orang yang
 * ikut di-commit ke repositori.
 */

const fs = require('fs');
const path = require('path');
const jpeg = require('jpeg-js');

const DEMO_DIR = path.join(
  path.dirname(require.resolve('@vladmandic/face-api/package.json')),
  'demo',
);

/**
 * Kotak wajah yang sudah diukur pada foto contoh (koordinat piksel).
 *
 * Catatan: potongan yang terlalu lebar bisa memuat sebagian wajah lain di
 * tepinya (mis. `sample3Left` pada margin 1.6 dan `sample2Right` pada margin
 * 2.2), sehingga detektor menolak foto dengan MULTIPLE_FACES. Pakai margin
 * 1.8–2.1 pada test.
 */
const FACES = Object.freeze({
  sample2Right: { file: 'sample2.jpg', box: { x: 1424, y: 152, width: 274, height: 259 } },
  sample3Left: { file: 'sample3.jpg', box: { x: 517, y: 350, width: 332, height: 277 } },
  sample3Middle: { file: 'sample3.jpg', box: { x: 1011, y: 246, width: 346, height: 314 } },
});

function demoFile(name) {
  return fs.readFileSync(path.join(DEMO_DIR, name));
}

/** Decode JPEG → { width, height, data: RGB }. */
function decode(buffer) {
  const raw = jpeg.decode(buffer, { useTArray: true });
  const rgb = new Uint8Array(raw.width * raw.height * 3);
  for (let i = 0, j = 0; i < raw.data.length; i += 4, j += 3) {
    rgb[j] = raw.data[i];
    rgb[j + 1] = raw.data[i + 1];
    rgb[j + 2] = raw.data[i + 2];
  }
  return { width: raw.width, height: raw.height, data: rgb };
}

/**
 * Potong area di sekitar wajah (persegi, margin kelipatan ukuran wajah) lalu
 * ubah ukurannya menjadi `size` × `size` — meniru foto yang dikirim aplikasi.
 */
function cropToJpeg(image, box, margin = 1.8, size = 512) {
  const side = Math.max(box.width, box.height) * margin;
  const centerX = box.x + box.width / 2;
  const centerY = box.y + box.height / 2;
  const x0 = Math.max(0, Math.round(centerX - side / 2));
  const y0 = Math.max(0, Math.round(centerY - side / 2));
  const width = Math.min(image.width - x0, Math.round(side));
  const height = Math.min(image.height - y0, Math.round(side));

  const pixels = new Uint8Array(size * size * 4);
  for (let y = 0; y < size; y += 1) {
    const sourceY = Math.min(image.height - 1, y0 + Math.floor((y / size) * height));
    for (let x = 0; x < size; x += 1) {
      const sourceX = Math.min(image.width - 1, x0 + Math.floor((x / size) * width));
      const source = (sourceY * image.width + sourceX) * 3;
      const target = (y * size + x) * 4;
      pixels[target] = image.data[source];
      pixels[target + 1] = image.data[source + 1];
      pixels[target + 2] = image.data[source + 2];
      pixels[target + 3] = 255;
    }
  }
  return Buffer.from(jpeg.encode({ data: pixels, width: size, height: size }, 85).data);
}

/** Foto JPEG polos (tidak ada wajah). */
function blankJpeg(size = 128, color = 200) {
  const data = new Uint8Array(size * size * 4);
  for (let i = 0; i < data.length; i += 4) {
    data[i] = color;
    data[i + 1] = color;
    data[i + 2] = color;
    data[i + 3] = 255;
  }
  return Buffer.from(jpeg.encode({ data, width: size, height: size }, 80).data);
}

const imageCache = new Map();

function demoImage(file) {
  if (!imageCache.has(file)) imageCache.set(file, decode(demoFile(file)));
  return imageCache.get(file);
}

/** Foto satu wajah (potongan) dari salah satu wajah yang dikenal. */
function faceCrop(face, margin = 1.8, size = 512) {
  const { file, box } = FACES[face];
  return cropToJpeg(demoImage(file), box, margin, size);
}

module.exports = { FACES, demoFile, demoImage, decode, cropToJpeg, blankJpeg, faceCrop };
