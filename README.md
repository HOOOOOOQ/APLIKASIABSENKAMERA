# SmartAbsen

Aplikasi absensi digital sekolah berbasis **pengenalan wajah** dengan nuansa
**glassy + manga**. Repositori ini berisi dua bagian:

- `mobile/` — aplikasi Flutter (Android) dengan Clean Architecture + Riverpod.
- `backend/` — API Node.js (Express + Mongoose) dengan autentikasi JWT.

---

## Status pengerjaan

Pengerjaan dibagi menjadi 6 fase. Setiap fase berhenti untuk menunggu konfirmasi.

| Fase | Cakupan | Status |
| --- | --- | --- |
| **1** | Setup project, design system glassy-manga, auth Google/email, onboarding akun, kunci aplikasi | **Selesai** — CI hijau: `flutter analyze` tanpa isu, 40 test lulus |
| 2 | Backend lengkap + MongoDB + RBAC + halaman admin | **Sedang berjalan**: autentikasi, sesi perangkat, kelas, seed, dan 19 test (termasuk integrasi MongoDB) sudah lulus; RBAC, halaman admin, edit profil, dan laporan menyusul |
| 3 | Kamera, deteksi wajah, liveness, absen + geofence | — |
| 4 | Izin/sakit, laporan, dashboard per role | — |
| 5 | Chat centang biru + notifikasi | — |
| 6 | Workflow build APK + dokumentasi Google setup | — |

Yang belum termasuk pada Fase 1 (menunggu fase berikutnya):

- **Edit profil lengkap** — halaman Profil saat ini menampilkan data akun, Pengaturan, Sesi, dan Logout. Form edit profil ditambahkan pada Fase 2 bersama endpoint `PUT /users/me`.
- **Daftar ulang wajah** — bergantung pada modul kamera & face embedding (Fase 3).

---

## Struktur folder

```text
.
├── .github/workflows/ci.yml          # Flutter analyze/test + backend test
├── docs/GOOGLE_SETUP.md              # panduan Google Sign-In langkah demi langkah
├── backend/                          # API Node.js + Express + Mongoose
│   ├── Dockerfile
│   ├── .env.example
│   ├── package.json
│   ├── src/
│   │   ├── app.js                    # konfigurasi Express (helmet, cors, rate limit)
│   │   ├── server.js                 # entry point + graceful shutdown
│   │   ├── config/                   # env (zod), database, logger
│   │   ├── constants/roles.js        # daftar role RBAC
│   │   ├── middlewares/              # auth, validate, errorHandler, rateLimit
│   │   ├── modules/
│   │   │   ├── auth/                 # register, login, Google, refresh, OTP, sesi
│   │   │   ├── users/                # model user + onboarding
│   │   │   ├── devices/              # sesi login per perangkat
│   │   │   └── classes/              # daftar kelas
│   │   ├── seeds/seed.js             # super admin + kelas contoh + akun demo
│   │   └── utils/                    # jwt, otp, mailer, userAgent, AppError
│   └── tests/                        # unit + integrasi (node:test + supertest)
└── mobile/                           # aplikasi Flutter
    ├── pubspec.yaml
    ├── analysis_options.yaml
    ├── android/                      # konfigurasi Android (package com.sekolah.smartabsen)
    ├── assets/
    │   ├── fonts/                    # Bangers, Comic Neue, M PLUS Rounded 1c (OFL)
    │   └── mascot/                   # maskot chibi (happy, sad, surprised)
    ├── lib/
    │   ├── main.dart
    │   ├── app.dart                  # MaterialApp.router + lifecycle (kunci aplikasi)
    │   ├── core/
    │   │   ├── config/               # AppConfig (--dart-define)
    │   │   ├── error/                # exceptions, failures, Result<T>
    │   │   ├── l10n/                 # AppLocalizations (ID default, EN)
    │   │   ├── network/              # Dio + interceptor JWT + refresh token
    │   │   ├── router/               # GoRouter + guard autentikasi
    │   │   ├── storage/              # secure storage (token) + shared preferences
    │   │   ├── theme/                # warna, tipografi, GlassTheme, AppTheme
    │   │   ├── utils/                # validator, formatter
    │   │   └── widgets/              # DESIGN SYSTEM glassy-manga
    │   └── features/
    │       ├── auth/                 # domain / data / presentation
    │       ├── classes/
    │       ├── home/
    │       ├── lock/                 # PIN + biometrik
    │       ├── onboarding/           # splash + onboarding 3 halaman
    │       └── settings/
    └── test/                         # unit test + widget test
```

---

## Prasyarat

| Kebutuhan | Versi |
| --- | --- |
| Flutter | channel stable, ≥ 3.29 (Dart ≥ 3.7 — dibutuhkan `google_sign_in` 7.x dan `flutter_lints` 6.x) |
| Node.js | ≥ 20 (disarankan 22) |
| MongoDB | lokal (`mongod`) atau MongoDB Atlas |
| JDK | 17 (build Android) |
| Android SDK | API 36 (compileSdk), minSdk 24 |

> **Catatan tentang `material.dart`.** Flutter 3.47+ menandai
> `package:flutter/material.dart` sebagai *deprecated* dan mengarahkan ke
> `package:material_ui/material_ui.dart`. Proyek ini sengaja tetap memakai
> `material.dart` agar bisa dibangun di semua Flutter stable (≥ 3.29), dan
> peringatan deprecasi tersebut diabaikan di `mobile/analysis_options.yaml`.
> Migrasi ke `material_ui` dilakukan setelah API-nya stabil.

---

## Backend

### 1. Instalasi

```bash
cd backend
npm install
cp .env.example .env
```

### 2. Isi `.env`

Variabel wajib:

```env
MONGODB_URI=mongodb://127.0.0.1:27017/smartabsen
JWT_ACCESS_SECRET=<string acak ≥ 32 karakter>
JWT_REFRESH_SECRET=<string acak ≥ 32 karakter>
```

Buat secret acak:

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Variabel opsional (Fase 1):

| Variabel | Fungsi |
| --- | --- |
| `GOOGLE_CLIENT_ID` | Client ID **Web** untuk verifikasi idToken. Kosongkan bila belum dipakai. |
| `SMTP_HOST`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM` | Pengiriman OTP. Kosong → OTP dicetak di log server. |
| `OTP_DEBUG=true` | Menyertakan OTP pada respons `/auth/forgot-password` (khusus development). |
| `CORS_ORIGINS` | Daftar origin browser yang diizinkan (pisahkan koma). Kosong = hanya aplikasi mobile. |
| `SUPER_ADMIN_EMAIL`, `SUPER_ADMIN_PASSWORD` | Akun super admin awal. |

### 3. Seed data

```bash
npm run seed
```

Yang dibuat:
- **Super admin** dari `SUPER_ADMIN_*` (password acak dicetak bila tidak diisi).
- **7 kelas contoh** (X IPA 1, X IPS 1, XI IPA 1, dst.).
- **Akun demo** (hanya di development atau bila `SEED_DEMO_PASSWORD` diisi):
  `siswa@smartabsen.sch.id` (aktif) dan `calon@smartabsen.sch.id` (pending).

### 4. Menjalankan

```bash
npm run dev     # nodemon
npm start       # produksi
```

Server berjalan di `http://0.0.0.0:4000`. Cek kesehatan:

```bash
curl http://localhost:4000/api/v1/health
```

### 5. Test

```bash
npm test

# beserta test integrasi (butuh MongoDB):
MONGODB_URI=mongodb://127.0.0.1:27017/smartabsen_test npm test
```

### 6. Docker

```bash
docker build -t smartabsen-backend .
docker run --env-file .env -p 4000:4000 smartabsen-backend
```

---

## Mobile

### 1. Instalasi

```bash
cd mobile
flutter pub get
```

### 2. Menjalankan di emulator Android

Backend harus berjalan di komputer. Dari sudut pandang emulator, komputer
adalah `10.0.2.2`.

```bash
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1 \
  --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID
```

> Cleartext HTTP hanya diizinkan pada build **debug**. Build release
> hanya mengizinkan HTTPS.

### 3. Menjalankan di perangkat fisik

Gunakan IP LAN komputer (bukan `localhost`), lalu jalankan `adb reverse` bila
perangkat dicolok via USB:

```bash
adb reverse tcp:4000 tcp:4000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:4000/api/v1
```

### 4. Analyze & test

```bash
flutter analyze
flutter test
```

### 5. Build APK

```bash
flutter build apk --release --split-per-abi \
  --dart-define=API_BASE_URL=https://api.sekolah.sch.id/api/v1 \
  --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID
```

Hasil di `mobile/build/app/outputs/flutter-apk/`.
Konfigurasi signing release dibaca dari `mobile/android/key.properties`
(lihat [docs/GOOGLE_SETUP.md](docs/GOOGLE_SETUP.md)). Workflow GitHub Actions
untuk build APK otomatis akan ditambahkan pada Fase 6.

---

## Endpoint API (Fase 1)

Semua respons berbentuk `{ "success": true, "data": ... }` atau
`{ "success": false, "error": { "code", "message", "details?" } }`.

| Metode | Endpoint | Auth | Keterangan |
| --- | --- | --- | --- |
| `GET` | `/api/v1/health` | — | Cek kesehatan server |
| `POST` | `/api/v1/auth/register` | — | Daftar dengan email + password |
| `POST` | `/api/v1/auth/login` | — | Login email + password |
| `POST` | `/api/v1/auth/google` | — | Login Google (body: `idToken`) |
| `POST` | `/api/v1/auth/refresh` | — | Rotasi access + refresh token |
| `POST` | `/api/v1/auth/forgot-password` | — | Kirim OTP ke email |
| `POST` | `/api/v1/auth/verify-otp` | — | Verifikasi OTP → `resetToken` |
| `POST` | `/api/v1/auth/reset-password` | — | Simpan password baru (cabut semua sesi) |
| `GET` | `/api/v1/auth/me` | Bearer | Profil pengguna saat ini |
| `POST` | `/api/v1/auth/logout` | Bearer | Cabut sesi perangkat ini |
| `POST` | `/api/v1/auth/logout-all` | Bearer | Cabut semua sesi |
| `GET` | `/api/v1/auth/sessions` | Bearer | Daftar sesi login aktif |
| `DELETE` | `/api/v1/auth/sessions/:id` | Bearer | Cabut satu sesi |
| `POST` | `/api/v1/users/onboarding` | Bearer | Pilih peran + NIS/NIP/kelas |
| `GET` | `/api/v1/classes` | — | Daftar kelas (untuk onboarding) |

---

## Design system

Semua komponen ada di `mobile/lib/core/widgets/`:

| Komponen | Kegunaan |
| --- | --- |
| `GlassScaffold` | Latar gradasi ungu-biru-pink + blob cahaya + screentone |
| `GlassCard` | Kartu kaca (`BackdropFilter`) dengan border putih tipis |
| `GlassButton` | Tombol gradasi (primary/secondary/danger/success) + loading |
| `GlassTextField` | Input bergaya kaca dengan validasi |
| `GlassAppBar` | App bar blur dengan judul bergaya komik |
| `GlassBottomNav` | Bottom nav kaca dengan indikator pil bergradasi |
| `MangaPanel` | Panel bergaris tinta tebal + bayangan keras + caption |
| `SpeechBubble` | Balon ucapan untuk pesan, toast, dan empty state |
| `OnomatopoeiaBurst` / `showSuccessBurst` | Efek "DOKI!", "PING!", "SUGOI!" |
| `MangaToast` | Toast berbentuk balon ucapan |
| `Shimmer` / `ShimmerBox` | Placeholder loading |
| `MangaEmptyState` | Empty state: maskot + balon ucapan + tombol aksi |
| `MascotWidget` | Maskot chibi (3 mood) dengan fallback gambar |
| `ScreentoneBackground` / `SpeedLines` | Latar titik halftone & garis fokus |

Tema terang/gelap dan bahasa (Indonesia/Inggris) diatur dari **Pengaturan**.

---

## CI

`.github/workflows/ci.yml` berjalan pada setiap push dan pull request:

- **mobile**: `flutter pub get` → `flutter analyze` → `flutter test --coverage`.
- **backend**: `npm ci` → syntax check → `npm test` (unit + integrasi dengan MongoDB).

Jika analyze atau test gagal, output lengkapnya disimpan ke tab **Checks**
pada commit terkait, sehingga bisa dibaca tanpa mengunduh log.

Workflow `workflow_dispatch` menyediakan opsi membangun APK debug untuk
memverifikasi konfigurasi Android.

---

## Keamanan

- Tidak ada secret di dalam repositori: konfigurasi lewat `.env`
  (backend) dan `--dart-define` (Flutter). `.env`, `key.properties`, `*.jks`,
  dan `google-services.json` diabaikan Git.
- Password di-hash dengan bcrypt (12 round); refresh token disimpan sebagai
  hash SHA-256; OTP disimpan sebagai hash dengan batas percobaan.
- Rate limiting (umum, autentikasi, OTP), `helmet`, CORS ketat, validasi Zod.
- Build release: `minifyEnabled` + `shrinkResources` + aturan ProGuard.

---

## Lisensi aset

Font di `mobile/assets/fonts/` berlisensi **SIL Open Font License 1.1**
(Bangers, Comic Neue, M PLUS Rounded 1c) — teks lisensi disertakan.
Aset maskot dibuat khusus untuk proyek ini.
