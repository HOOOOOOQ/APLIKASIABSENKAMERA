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
| **2** | RBAC, halaman admin, edit profil, impor/ekspor Excel, laporan, audit log | **Selesai** — CI hijau: `flutter analyze` tanpa isu, 93 test mobile + 37 test backend (termasuk integrasi MongoDB) lulus |
| 3 | Kamera, deteksi wajah, liveness, absen + geofence | — |
| 4 | Izin/sakit, laporan, dashboard per role | — |
| 5 | Chat centang biru + notifikasi | — |
| 6 | Workflow build APK + dokumentasi Google setup | — |

Catatan Fase 2:

- **RBAC**: 11 role (termasuk `orang_tua`) × 26 permission di
  `backend/src/constants/permissions.js`, dicerminkan di
  `mobile/lib/features/admin/domain/permissions.dart`. Otorisasi sesungguhnya
  tetap di server; matriks di aplikasi hanya untuk menyembunyikan menu/tombol.
- **Panel admin di aplikasi**: daftar akun (setujui / tolak / tangguhkan /
  aktifkan), laporan absensi, dan audit log. Kartu panel hanya muncul untuk role
  yang punya permission untuk salah satu menu tersebut.
- **Impor/ekspor Excel** tersedia sebagai endpoint API (lihat tabel endpoint)
  dan sudah punya tombol di aplikasi: menu **Menu Excel** di halaman daftar
  akun (ekspor mengikuti filter yang sedang aktif, impor, unduh template) dan
  menu **Ekspor laporan** di halaman laporan (Excel atau PDF). File hasil
  unduhan disimpan lewat lembar berbagi sistem (`share_plus`), sedangkan file
  impor dipilih lewat Storage Access Framework (`file_selector`). Tombol hanya
  muncul bila role punya permission `users.export`, `users.import`, atau
  `reports.export`.
- **Fail closed laporan**: bila matriks permission di database gagal dimuat,
  endpoint laporan menolak akses (`403`) alih-alih memakai matriks konstanta
  yang bisa lebih longgar daripada ketetapan admin.
- **Test paritas RBAC**: `backend/tests/rbacParity.test.js` mem-parse
  `permissions.dart` dan `user.dart` di mobile lalu membandingkannya dengan
  konstanta backend (daftar role, daftar permission, matriks role → permission,
  permission tingkat admin, role onboarding, role guru), sehingga keduanya
  tidak bisa berbeda diam-diam.
- **Edit profil & ganti kata sandi** lewat `PUT /users/me` dan
  `PUT /users/me/password`, dapat diakses dari halaman Profil.

Yang belum termasuk (menunggu fase berikutnya):

- **Absensi lewat kamera & daftar ulang wajah** — bergantung pada modul kamera
  dan face embedding (Fase 3).
- **Izin/sakit, chat, dan notifikasi** — Fase 4 dan 5.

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
│   │   ├── constants/                # roles.js + permissions.js (matriks RBAC)
│   │   ├── middlewares/              # auth, validate, errorHandler, rateLimit, rbac, upload
│   │   ├── modules/
│   │   │   ├── auth/                 # register, login, Google, refresh, OTP, sesi
│   │   │   ├── users/                # profil, daftar & status akun, impor/ekspor Excel
│   │   │   ├── devices/              # sesi login per perangkat
│   │   │   ├── classes/              # kelas + daftar siswa
│   │   │   ├── subjects/             # mata pelajaran
│   │   │   ├── schedules/            # jadwal (deteksi bentrok)
│   │   │   ├── attendances/          # absensi harian + input manual
│   │   │   ├── reports/              # rekap absensi, dashboard, ekspor XLSX/PDF
│   │   │   ├── roles/                # matriks role → permission
│   │   │   ├── audit/                # audit log
│   │   │   └── settings/             # pengaturan sekolah + geofence
│   │   ├── seeds/                    # seed.js + migrateIndexes.js
│   │   └── utils/                    # jwt, otp, mailer, userAgent, AppError, excel, pdf, scope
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
    │       ├── admin/                # panel admin: akun, laporan, audit log
    │       ├── auth/                 # domain / data / presentation + edit profil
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
| Flutter | channel stable, ≥ 3.32 (Dart ≥ 3.8 — `flutter_lints` 6.x; `google_sign_in` 7.x butuh Dart ≥ 3.7) |
| Node.js | ≥ 20 (disarankan 22) |
| MongoDB | lokal (`mongod`) atau MongoDB Atlas |
| JDK | 17 (build Android) |
| Android SDK | API 36 (compileSdk), minSdk 24 |

> **Catatan tentang `material.dart`.** Flutter 3.47+ menandai
> `package:flutter/material.dart` sebagai *deprecated* dan mengarahkan ke
> `package:material_ui/material_ui.dart`. Proyek ini sengaja tetap memakai
> `material.dart` agar bisa dibangun di semua Flutter stable (≥ 3.32), dan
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

Variabel opsional:

| Variabel | Fungsi |
| --- | --- |
| `GOOGLE_CLIENT_ID` | Client ID **Web** untuk verifikasi idToken. Kosongkan bila belum dipakai. |
| `SMTP_HOST`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM` | Pengiriman OTP. Kosong → OTP dicetak di log server. |
| `OTP_DEBUG=true` | Menyertakan OTP pada respons `/auth/forgot-password` (khusus development). |
| `CORS_ORIGINS` | Daftar origin browser yang diizinkan (pisahkan koma). Kosong = hanya aplikasi mobile. |
| `SUPER_ADMIN_EMAIL`, `SUPER_ADMIN_PASSWORD` | Akun super admin awal. |
| `SCHOOL_TIMEZONE` | Zona waktu sekolah untuk tanggal & jam absen (bawaan `Asia/Jakarta`). |
| `FACE_MATCH_MAX_DISTANCE` | Batas jarak descriptor wajah saat absen (bawaan `0.4`; makin kecil makin ketat). |
| `ATTENDANCE_REQUIRE_GEOFENCE` | `true` = absen ditolak bila di luar radius geofence atau geofence belum diatur. |
| `ATTENDANCE_ENFORCE_TIME_WINDOW` | `true` = absen hanya diterima pada jam yang diatur admin. |
| `ATTENDANCE_MAX_GPS_ACCURACY_M` | Akurasi GPS maksimum (meter) agar absen diterima (bawaan `100`). |
| `ATTENDANCE_RATE_LIMIT_MAX` | Batas percobaan absen/pendaftaran wajah per akun per 5 menit (bawaan `12`). |

### 3. Seed data

```bash
npm run seed
```

Yang dibuat:
- **Super admin** dari `SUPER_ADMIN_*` (password acak dicetak bila tidak diisi).
- **7 kelas contoh** (X IPA 1, X IPS 1, XI IPA 1, dst.).
- **10 mata pelajaran contoh** (Matematika, Bahasa Indonesia, dst.).
- **Akun demo** (hanya di development atau bila `SEED_DEMO_PASSWORD` diisi):
  `siswa@smartabsen.sch.id` (aktif) dan `calon@smartabsen.sch.id` (pending).

Index dibuat otomatis saat development/test. Di production (`autoIndex: false`)
jalankan migrasi index sekali:

```bash
npm run migrate
```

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
(lihat [docs/GOOGLE_SETUP.md](docs/GOOGLE_SETUP.md)). CI juga membangun APK
debug dan release pada setiap push (lihat bagian **CI**).

---

## Endpoint API

Semua respons berbentuk `{ "success": true, "data": ... }` atau
`{ "success": false, "error": { "code", "message", "details?" } }`.

### Fase 1 — autentikasi, sesi, onboarding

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

### Fase 2 — profil, RBAC, admin, laporan, audit log

Kolom **Akses** berisi permission yang dibutuhkan (`Bearer` = cukup token).
Akun yang belum aktif ditolak dengan `403 ACCOUNT_NOT_ACTIVE`.

| Metode | Endpoint | Akses | Keterangan |
| --- | --- | --- | --- |
| `PUT` | `/api/v1/users/me` | Bearer | Edit profil sendiri (nama, HP, bio, tanggal lahir, alamat, URL foto) |
| `PUT` | `/api/v1/users/me/password` | Bearer | Ganti kata sandi; sesi lain dicabut |
| `GET` | `/api/v1/users` | `users.read` | Daftar akun (filter `role`, `status`, `search`, `page`, `limit`) |
| `GET` | `/api/v1/users/stats` | `users.read` | Jumlah akun per status & role |
| `GET` | `/api/v1/users/export` | `users.export` | Ekspor daftar akun (XLSX) |
| `GET` | `/api/v1/users/import/template` | `users.import` | Template impor akun (XLSX) |
| `POST` | `/api/v1/users/import` | `users.import` | Impor akun dari XLSX (multipart `file`) |
| `GET` | `/api/v1/users/:id` | `users.read` | Detail akun |
| `PATCH` | `/api/v1/users/:id` | `users.update` | Ubah data akun (nama, role, kelas, NIS/NIP, title) |
| `PATCH` | `/api/v1/users/:id/status` | `users.approve` | `approve` / `reject` / `suspend` / `activate` (alasan wajib untuk tolak/tangguhkan) |
| `DELETE` | `/api/v1/users/:id` | `users.delete` | Hapus akun |
| `GET` | `/api/v1/classes/all` | `classes.read` | Semua kelas, termasuk yang nonaktif |
| `GET` | `/api/v1/classes/:id/students` | `users.read` atau `attendance.read.class` | Daftar siswa satu kelas |
| `POST` / `PATCH` / `DELETE` | `/api/v1/classes`, `/api/v1/classes/:id` | `classes.manage` | Kelola kelas |
| `GET` | `/api/v1/subjects` | `subjects.read` | Daftar mata pelajaran |
| `POST` / `PATCH` / `DELETE` | `/api/v1/subjects`, `/api/v1/subjects/:id` | `subjects.manage` | Kelola mata pelajaran |
| `GET` | `/api/v1/schedules` | `schedules.read` | Daftar jadwal |
| `POST` / `PATCH` / `DELETE` | `/api/v1/schedules`, `/api/v1/schedules/:id` | `schedules.manage` | Kelola jadwal (`409 SCHEDULE_CONFLICT` bila bentrok) |
| `GET` | `/api/v1/attendances` | Bearer | Absensi harian sesuai cakupan role (sendiri / kelas / sekolah) |
| `POST` | `/api/v1/attendances/manual` | `attendance.manage` | Input absensi manual |
| `PATCH` / `DELETE` | `/api/v1/attendances/:id` | `attendance.manage` | Ubah / hapus catatan absensi |
| `GET` | `/api/v1/reports/attendance` | `reports.all` atau `reports.class` | Rekap absensi per siswa & per hari (`from`, `to`, `classId`; bawaan 7 hari) |
| `GET` | `/api/v1/reports/attendance/export` | `reports.export` | Unduh rekap (`format=xlsx` atau `pdf`) |
| `GET` | `/api/v1/reports/dashboard` | permission tingkat sekolah | Ringkasan sekolah (akun, kelas, absensi hari ini, audit terbaru) |
| `GET` | `/api/v1/audit-logs` | `audit.read` | Daftar audit log (`page`, `limit` ≤ 100, `actorId`, `action`, `targetType`, `from`, `to`) |
| `GET` | `/api/v1/audit-logs/actions` | `audit.read` | Daftar action unik (untuk filter) |
| `GET` | `/api/v1/roles` | Bearer | Matriks role → permission |
| `PATCH` | `/api/v1/roles/:name` | role `super_admin` | Ubah permission role |
| `GET` | `/api/v1/settings` | Bearer | Pengaturan sekolah (dibuat default bila belum ada) |
| `PUT` | `/api/v1/settings` | `settings.manage` | Simpan pengaturan sekolah + geofence |

Aksi penting dicatat ke audit log: perubahan status/data/penghapusan akun,
impor akun, ekspor laporan, perubahan role, pengaturan sekolah, jadwal, kelas,
mata pelajaran, serta absensi manual.

### Fase 3 — absen kamera (wajah + liveness + geofence)

Pencocokan wajah dilakukan di server dengan model
[`@vladmandic/face-api`](https://github.com/vladmandic/face-api) (backend WASM,
tanpa library native). Foto dikirim sebagai JPEG ke memori, dihitung menjadi
descriptor 128 angka, lalu dibuang — **foto tidak pernah disimpan**.

| Metode | Endpoint | Akses | Keterangan |
| --- | --- | --- | --- |
| `GET` | `/api/v1/attendances/me/today` | Bearer | Ringkasan hari ini: jam absen, fase, geofence, status wajah, catatan absen, `canCheckIn` / `canCheckOut` |
| `GET` | `/api/v1/attendances/me/history` | Bearer | Riwayat absensi sendiri (`from`, `to`, `limit` ≤ 100) |
| `POST` | `/api/v1/attendances/check-in` | `attendance.checkin` | Absen masuk (multipart `photo` JPEG, `latitude`, `longitude`, `accuracy`, `liveness`; header `X-Device-Id`) |
| `POST` | `/api/v1/attendances/check-out` | `attendance.checkin` | Absen pulang (format sama dengan check-in) |
| `GET` | `/api/v1/faces/status` | Bearer | Status pendaftaran wajah sendiri |
| `POST` | `/api/v1/faces/enroll` | `attendance.checkin` | Daftarkan/ganti wajah sendiri (multipart `photos`: 3–5 JPEG, satu wajah per foto) |
| `DELETE` | `/api/v1/faces/me` | Bearer | Hapus wajah sendiri (wajib daftar ulang sebelum absen) |
| `DELETE` | `/api/v1/faces/:userId` | `users.update` | Admin menghapus wajah pengguna |

Aturan:

- **1 akun = 1 perangkat**: login baru mencabut sesi lain (kecuali `super_admin`).
  Absen hanya diterima bila header `X-Device-Id` sama dengan perangkat sesi
  login (`403 DEVICE_MISMATCH`).
- **Geofence**: jarak ke titik sekolah dihitung dengan rumus haversine dan
  disimpan pada catatan absensi (`403 OUTSIDE_GEOFENCE`).
- **Liveness**: aplikasi menjalankan tantangan kedip / toleh / senyum; server
  memeriksa bahwa minimal 2 jenis tantangan berbeda dilaporkan selesai.
- **Jam absen**: status `terlambat` diberikan bila melewati `lateAfter`.
- **Rate limit**: percobaan absen dan pendaftaran wajah dibatasi per akun.

Kode error: `FACE_NOT_REGISTERED`, `FACE_MISMATCH`, `FACE_NOT_DETECTED`,
`MULTIPLE_FACES`, `INVALID_IMAGE`, `IMAGE_TOO_LARGE`, `TOO_FEW_SAMPLES`,
`TOO_MANY_SAMPLES`, `ENROLLMENT_INCONSISTENT`, `PHOTO_REQUIRED`,
`LIVENESS_REQUIRED`, `LIVENESS_FAILED`, `INVALID_COORDINATE`,
`GPS_ACCURACY_LOW`, `GEOFENCE_NOT_CONFIGURED`, `OUTSIDE_GEOFENCE`,
`CHECK_IN_WINDOW_CLOSED`, `CHECK_OUT_WINDOW_CLOSED`, `ALREADY_CHECKED_IN`,
`NOT_CHECKED_IN`, `ALREADY_CHECKED_OUT`, `CHECK_OUT_NOT_ALLOWED`,
`DEVICE_ID_REQUIRED`, `SESSION_REVOKED`, `DEVICE_MISMATCH`.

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

- **mobile**: `flutter pub get` → `flutter analyze` → `flutter test --coverage`
  → build APK debug → build APK release → verifikasi tanda tangan → unggah
  artifact `smartabsen-debug-apk` dan `smartabsen-release-apk`.
- **backend**: `npm ci` → syntax check → `npm test` (unit + integrasi dengan MongoDB).

Jika analyze atau test gagal, ringkasan tiap test yang gagal disimpan ke tab
**Checks** pada commit terkait, sehingga bisa dibaca tanpa mengunduh log.

### Signing APK release di CI

APK release ditandatangani dengan keystore dari GitHub Secrets berikut:

| Secret | Isi |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Isi file `.jks` di-encode base64 (`base64 -w0 upload-keystore.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Password keystore |
| `ANDROID_KEY_ALIAS` | Alias kunci |
| `ANDROID_KEY_PASSWORD` | Password kunci |

Bila `ANDROID_KEYSTORE_BASE64` belum diisi, build release tetap berjalan tetapi
ditandatangani dengan **debug key**; ringkasan job akan menandainya. Cara
membuat keystore ada di [docs/GOOGLE_SETUP.md](docs/GOOGLE_SETUP.md).

---

## Keamanan

- Tidak ada secret di dalam repositori: konfigurasi lewat `.env`
  (backend) dan `--dart-define` (Flutter). `.env`, `key.properties`, `*.jks`,
  dan `google-services.json` diabaikan Git.
- Password di-hash dengan bcrypt (12 round); refresh token disimpan sebagai
  hash SHA-256; OTP disimpan sebagai hash dengan batas percobaan.
- Rate limiting (umum, autentikasi, OTP), `helmet`, CORS ketat, validasi Zod.
- Build release memakai keystore dari secret CI; R8 (`minifyEnabled` /
  `shrinkResources`) sengaja dimatikan sampai aturan ProGuard per plugin diuji
  di perangkat. Aturannya sudah tersedia di `mobile/android/app/proguard-rules.pro`.

---

## Lisensi aset

Font di `mobile/assets/fonts/` berlisensi **SIL Open Font License 1.1**
(Bangers, Comic Neue, M PLUS Rounded 1c) — teks lisensi disertakan.
Aset maskot dibuat khusus untuk proyek ini.
