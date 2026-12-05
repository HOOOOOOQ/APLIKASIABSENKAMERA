# Panduan Setup Google Sign-In — SmartAbsen

Dokumen ini menjelaskan langkah demi langkah mengaktifkan **Login dengan Google**
di aplikasi Flutter SmartAbsen, mulai dari package name, keystore, SHA-1/SHA-256,
konfigurasi Google Cloud Console, sampai troubleshooting.

> Ganti semua placeholder berikut dengan nilai milikmu:
> - `YOUR_PACKAGE_NAME` — contoh: `com.sekolah.smartabsen`
> - `YOUR_SHA1` — contoh: `A1:B2:C3:...:FF`
> - `YOUR_WEB_CLIENT_ID` — contoh: `1234567890-abcdefg.apps.googleusercontent.com`

---

## 0. Ringkasan alur

```text
[Flutter]  GoogleSignIn.instance.initialize(serverClientId: YOUR_WEB_CLIENT_ID)
     │            └─ serverClientId = OAuth Client ID tipe WEB
     ▼
[Flutter]  authenticate()  ──►  idToken (JWT)
     │
     ▼  POST /api/v1/auth/google  { "idToken": "..." }
[Backend]  OAuth2Client.verifyIdToken({ idToken, audience: GOOGLE_CLIENT_ID })
     │            └─ GOOGLE_CLIENT_ID = OAuth Client ID tipe WEB (sama persis)
     ▼
[Backend]  buat/ambil user  ──►  JWT access + refresh token
     │
     ▼
[Flutter]  simpan token di secure storage  ──►  user login
```

Dua jenis OAuth Client ID yang dibutuhkan:

| Jenis | Dipakai oleh | Isi |
| --- | --- | --- |
| **Android** | Google Play Services saat memilih akun | Package name + SHA-1 |
| **Web** | `serverClientId` di Flutter **dan** `GOOGLE_CLIENT_ID` di backend | Origin kosong (tidak perlu SHA) |

Keduanya **harus berada dalam project Google Cloud yang sama**.

---

## 1. Menentukan package name (applicationId)

Package name adalah identitas unik aplikasi di Android dan **tidak boleh diubah**
setelah aplikasi dipublikasikan ke Play Store.

Nilai yang dipakai di repositori ini: **`com.sekolah.smartabsen`**.

Tempat yang harus diubah bila ingin memakai nama lain:

| File | Yang diubah |
| --- | --- |
| `mobile/android/app/build.gradle.kts` | `namespace = "YOUR_PACKAGE_NAME"` dan `applicationId = "YOUR_PACKAGE_NAME"` |
| `mobile/android/app/src/main/kotlin/com/sekolah/smartabsen/MainActivity.kt` | baris `package com.sekolah.smartabsen` |
| Folder Kotlin | `mobile/android/app/src/main/kotlin/com/sekolah/smartabsen/` → `.../your/package/name/` |
| `mobile/android/app/src/main/AndroidManifest.xml` | tidak perlu diubah (Android modern memakai `namespace` dari Gradle; activity `.MainActivity` relatif terhadap namespace) |
| `mobile/android/app/src/debug/AndroidManifest.xml` & `src/profile/AndroidManifest.xml` | tidak perlu diubah |
| Google Cloud Console | package name harus sama persis |

### Rename otomatis dengan `package_change_app_package_name`

Tambahkan sebagai dev dependency di `mobile/pubspec.yaml`:

```yaml
dev_dependencies:
  package_change_app_package_name: ^1.1.0
```

Lalu jalankan dari folder `mobile/`:

```bash
# Dart >= 2.19
dart run package_change_app_package_name:main --android-package-name=YOUR_PACKAGE_NAME

# Flutter lama
flutter pub run package_change_app_package_name:main --android-package-name=YOUR_PACKAGE_NAME
```

Setelah itu periksa `android/app/build.gradle.kts` — `namespace`/`applicationId`
kadang perlu dirapikan manual. Hapus dependensi tersebut lagi bila tidak
dipakai rutin.

> **Catatan:** `applicationId` boleh berbeda dari `namespace` (mis. `namespace`
> = `com.sekolah.smartabsen`, `applicationId` = `com.sekolah.smartabsen.debug`
> untuk build varian). Yang harus didaftarkan di Google Cloud adalah
> **applicationId** yang benar-benar dipasang di perangkat.

---

## 2. Membuat keystore release

Jalankan di terminal (JDK 17+):

```bash
keytool -genkey -v \
  -keystore upload-keystore.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias upload
```

Kamu akan diminta:
- **Keystore password** → simpan (ini `storePassword`)
- **Key password** → simpan (ini `keyPassword`; boleh sama dengan store password)
- Nama, organisasi, kota, negara (isi bebas)

Simpan `upload-keystore.jks` di tempat aman (mis. `mobile/android/upload-keystore.jks`)
dan **jangan pernah di-commit** — `.gitignore` sudah mengecualikan `*.jks`.

Buat `mobile/android/key.properties` (juga tidak di-commit):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=../upload-keystore.jks
```

`storeFile` relatif terhadap folder modul `android/app`, sehingga `../upload-keystore.jks`
berarti `mobile/android/upload-keystore.jks`.

Tanpa `key.properties`, build release otomatis memakai debug key
(lihat `signingConfig` di `mobile/android/app/build.gradle.kts`).

### 2.1 Keystore untuk CI (GitHub Actions)

CI membangun APK debug dan release pada setiap push. Supaya APK release
ditandatangani dengan keystore di atas, tambahkan **GitHub Secrets** berikut
pada repositori (Settings → Secrets and variables → Actions):

| Secret | Isi |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Isi `upload-keystore.jks` di-encode base64 |
| `ANDROID_KEYSTORE_PASSWORD` | Password keystore |
| `ANDROID_KEY_ALIAS` | Alias kunci (`upload`) |
| `ANDROID_KEY_PASSWORD` | Password kunci |

Linux/macOS:

```bash
base64 -w0 upload-keystore.jks            # Linux: salin output-nya
base64 -i upload-keystore.jks | pbcopy    # macOS
```

Windows (PowerShell):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Clipboard
```

Workflow men-decode keystore ke `android/app/upload-keystore.jks`, menulis
`android/key.properties`, lalu menghapusnya lagi setelah build. Secret tidak
pernah dicetak ke log. Bila `ANDROID_KEYSTORE_BASE64` belum diisi, build
release tetap berjalan dengan debug key dan ringkasan job menandainya.

---

## 3. Mengambil SHA-1 dan SHA-256

Google Play Services memverifikasi sidik jari sertifikat yang menandatangani APK.
Sidik jari **debug** dan **release** berbeda — daftarkan keduanya bila ingin
login Google jalan di kedua mode.

### 3.1 Debug keystore

```bash
keytool -list -v \
  -keystore ~/.android/debug.keystore \
  -alias androiddebugkey \
  -storepass android \
  -keypass android
```

Windows:

```powershell
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

> Bila file `~/.android/debug.keystore` belum ada, jalankan `flutter run` sekali
> (Android Studio juga membuatnya otomatis).

### 3.2 Release keystore

```bash
keytool -list -v -keystore upload-keystore.jks -alias upload
```

### 3.3 Via Gradle (paling praktis — menampilkan semua varian)

```bash
cd mobile/android
./gradlew signingReport
```

> `./gradlew` di-inject otomatis oleh Flutter pada build pertama. Bila file-nya
> belum ada, jalankan `flutter build apk --debug` (atau `flutter run`) sekali
> dari folder `mobile/`, lalu ulangi perintah di atas.

Salin nilai **SHA1** dan **SHA-256** dari varian yang sesuai:

```text
Variant: debug
Config: debug
Store: ~/.android/debug.keystore
Alias: AndroidDebugKey
SHA1: YOUR_SHA1
SHA-256: ...
```

### 3.4 Play App Signing (wajib bila rilis lewat Play Store)

Jika kamu mengaktifkan **Play App Signing**, APK yang benar-benar dijalankan
pengguna ditandatangani oleh Google, bukan oleh `upload-keystore.jks` milikmu.
Akibatnya SHA-1 release milikmu **tidak cocok** dan login Google gagal di
production.

Solusinya: daftarkan juga SHA-1 dari Play Console.

1. Buka [Google Play Console](https://play.google.com/console) → aplikasimu.
2. Menu **Test and release → Setup → App signing** (atau
   *Release → Setup → App integrity*).
3. Salin **SHA-1 certificate fingerprint** (dan SHA-256) dari
   **App signing key certificate**.
4. Tambahkan ke OAuth Client ID Android di Google Cloud Console.

---

## 4. Google Cloud Console / Firebase

### 4.1 Membuat project

1. Buka [Google Cloud Console](https://console.cloud.google.com/).
2. Klik selector project di kiri atas → **New Project**.
3. Nama project, mis. `SmartAbsen` → **Create**.
4. Pastikan project tersebut terpilih.

> Alternatif: buat project lewat [Firebase Console](https://console.firebase.google.com/)
> — Firebase otomatis membuat project Google Cloud yang setara.

### 4.2 Mengaktifkan Google People API (opsional)

Login dasar hanya butuh OAuth. Namun bila nanti ingin membaca profil lebih
lengkap, aktifkan **People API** di *APIs & Services → Library*.

### 4.3 OAuth consent screen

1. Menu **APIs & Services → OAuth consent screen** (di UI baru:
   *Google Auth Platform → Branding / Audience*).
2. User type:
   - **Internal** — hanya untuk domain Google Workspace sekolah (paling aman).
   - **External** — untuk umum. Selama status **Testing**, hanya email yang
     ditambahkan sebagai **Test users** yang bisa login.
3. Isi:
   - App name: `SmartAbsen`
   - User support email
   - App logo (opsional)
   - App domain: website sekolah (opsional)
   - Developer contact email
4. **Data Access / Scopes**: tambahkan `openid`, `.../auth/userinfo.email`,
   `.../auth/userinfo.profile` (default untuk Google Sign-In).
5. **Test users**: tambahkan email guru/siswa yang akan menguji.
6. Simpan. Untuk produksi, klik **Publish app** agar semua pengguna bisa login.

### 4.4 OAuth Client ID tipe Android

1. Menu **APIs & Services → Credentials** → **Create credentials → OAuth client ID**.
2. Application type: **Android**.
3. Name: `SmartAbsen Android (debug)` (dan buat satu lagi untuk release).
4. **Package name**: `YOUR_PACKAGE_NAME` (contoh `com.sekolah.smartabsen`).
5. **SHA-1 certificate fingerprint**: `YOUR_SHA1`.
6. **Create** → Client ID Android tidak perlu disalin ke kode.

Ulangi untuk:
- keystore **debug**,
- keystore **release**,
- **Play App Signing** (bila dipakai).

> Beberapa SHA-1 boleh didaftarkan pada satu OAuth Client ID Android
> (klik **Add SHA-1**), atau buat client terpisah — keduanya sah.

### 4.5 OAuth Client ID tipe Web

1. **Create credentials → OAuth client ID**.
2. Application type: **Web application**.
3. Name: `SmartAbsen Web (server)`.
4. **Authorized JavaScript origins**: boleh dikosongkan untuk aplikasi mobile.
5. **Authorized redirect URIs**: boleh dikosongkan.
6. **Create** → salin **Client ID** → inilah `YOUR_WEB_CLIENT_ID`.

Client ID ini dipakai di dua tempat:

| Tempat | Nama variabel |
| --- | --- |
| Flutter (`--dart-define`) | `GOOGLE_WEB_CLIENT_ID` |
| Backend (`.env`) | `GOOGLE_CLIENT_ID` |

---

## 5. google-services.json (Firebase)

`google-services.json` **tidak wajib** untuk Google Sign-In. File ini
diperlukan untuk layanan Firebase (khususnya **Firebase Cloud Messaging** yang
akan dipakai pada Fase 5).

Jika kamu sudah memakai Firebase:

1. Buka [Firebase Console](https://console.firebase.google.com/) → project yang sama.
2. **Project settings → General → Your apps → Add app → Android**.
3. Isi package name `YOUR_PACKAGE_NAME` (dan opsional SHA-1 debug/release).
4. Unduh `google-services.json` → simpan ke `mobile/android/app/google-services.json`.
5. File tersebut **tidak di-commit** (sudah ada di `.gitignore`); pada CI
   disuntikkan dari GitHub Secret (lihat Fase 6).

Aktifkan plugin Google Services di Gradle:

`mobile/android/settings.gradle.kts` — tambahkan pada blok `plugins`:

```kotlin
id("com.google.gms.google-services") version "4.4.2" apply false
```

`mobile/android/app/build.gradle.kts` — tambahkan pada blok `plugins`:

```kotlin
id("com.google.gms.google-services")
```

> Build akan gagal bila plugin aktif tetapi `google-services.json` tidak ada.
> Karena itu pada Fase 1 plugin ini **belum** dipasang.

---

## 6. Contoh kode

### 6.1 Flutter — mengambil idToken

Implementasi lengkap ada di
`mobile/lib/features/auth/data/datasources/google_auth_service.dart`.

```dart
import 'package:google_sign_in/google_sign_in.dart';

final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

Future<void> initGoogleSignIn() async {
  // serverClientId = OAuth Client ID tipe WEB (bukan Android!)
  await _googleSignIn.initialize(
    serverClientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
  );
}

Future<String?> signInAndGetIdToken() async {
  try {
    final GoogleSignInAccount account = await _googleSignIn.authenticate();
    return account.authentication.idToken; // JWT untuk diverifikasi backend
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) return null; // dibatalkan
    rethrow;
  }
}
```

Menjalankan aplikasi dengan konfigurasi Google:

```bash
cd mobile
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1 \
  --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID
```

### 6.2 Backend — verifikasi idToken

Implementasi lengkap ada di `backend/src/modules/auth/auth.service.js`.

```js
const { OAuth2Client } = require('google-auth-library');
const oauthClient = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);

async function verifyGoogleIdToken(idToken) {
  const ticket = await oauthClient.verifyIdToken({
    idToken,
    audience: process.env.GOOGLE_CLIENT_ID, // Client ID tipe WEB
  });
  const payload = ticket.getPayload();
  // payload.sub           → ID unik Google (simpan sebagai googleId)
  // payload.email         → email
  // payload.email_verified
  // payload.name, payload.picture
  if (!payload.email_verified) throw new Error('Email belum terverifikasi');
  return payload;
}
```

`audience` wajib sama dengan `serverClientId` yang dipakai Flutter. Jika tidak,
`verifyIdToken` melempar error dan login ditolak.

---

## 7. Troubleshooting

| Gejala / Kode error | Penyebab umum | Solusi |
| --- | --- | --- |
| **`ApiException: 10` / `DEVELOPER_ERROR`** (`GoogleSignInExceptionCode.clientConfigurationError`) | Package name atau SHA-1 tidak cocok dengan yang terdaftar; OAuth Client Android belum dibuat; `serverClientId` salah | Pastikan `applicationId` = package name di Cloud Console; daftarkan SHA-1 keystore yang dipakai build tersebut (debug/release/Play); salin ulang Client ID **Web** ke `GOOGLE_WEB_CLIENT_ID` |
| **`ApiException: 12500` / `SIGN_IN_FAILED`** (`providerConfigurationError`) | OAuth consent screen belum dikonfigurasi; project belum punya OAuth client; Google Play Services lama | Lengkapi consent screen (bagian 4.3); pastikan Client ID Android & Web ada di project yang sama; update Google Play Services di perangkat/emulator (gunakan image emulator dengan Play Services) |
| **`ApiException: 12501` / `SIGN_IN_CANCELLED`** (`canceled`) | Pengguna menutup dialog pilih akun | Bukan error — perlakukan sebagai pembatalan (kode SmartAbsen mengabaikan kasus ini) |
| **`ApiException: 12502`** | Koneksi bermasalah atau Play Services tidak tersedia | Cek internet; pakai emulator image "Google APIs"/"Google Play"; pastikan perangkat punya Play Services |
| **Login berhasil di debug, gagal di release** | APK release ditandatangani keystore lain → SHA-1 berbeda | Tambahkan SHA-1 keystore release (`keytool -list -v -keystore upload-keystore.jks`); bila memakai Play App Signing tambahkan SHA-1 dari Play Console; build ulang |
| **Berhasil di emulator, gagal di HP fisik** | SHA-1 perangkat/emulator berbeda, atau HP tanpa Play Services | Daftarkan SHA-1 yang benar; pastikan Google Play Services terpasang & terbaru |
| **`idToken` null / kosong** | `serverClientId` belum diisi atau berisi Client ID Android | Isi `GOOGLE_WEB_CLIENT_ID` dengan Client ID tipe **Web**; pastikan `initialize()` dipanggil sebelum `authenticate()` |
| **Backend menolak token (`INVALID_GOOGLE_TOKEN`)** | `GOOGLE_CLIENT_ID` backend ≠ `serverClientId` Flutter; token kedaluwarsa; clock server meleset | Samakan kedua Client ID; sinkronkan waktu server (NTP); token Google berumur pendek — kirim segera setelah login |
| **`403: access_denied` / "Access blocked: app not verified"** | Consent screen masih *Testing* dan email pengguna belum terdaftar sebagai test user | Tambahkan email ke **Test users**, atau publish app |
| **"This app isn't verified"** (dialog peringatan) | Consent screen belum dipublikasikan | Klik *Advanced → Go to SmartAbsen (unsafe)* saat uji; publish untuk produksi |
| **`Error 400: redirect_uri_mismatch`** | Konfigurasi pada Client ID Web | Untuk aplikasi mobile, hapus redirect URI yang salah; tidak perlu redirect URI |
| **Login Google macet setelah ganti package name** | Package name lama masih dipakai di Cloud Console | Buat OAuth Client Android baru dengan package name baru + SHA-1 |
| **`PlatformException(sign_in_failed, ...)`** | Konflik beberapa plugin auth / `MainActivity` bukan `FlutterFragmentActivity` | SmartAbsen sudah memakai `FlutterFragmentActivity`; pastikan tidak ada inisialisasi `GoogleSignIn` lama (`GoogleSignIn()` constructor lawas) yang tersisa |

---

## 8. Checklist akhir

- [ ] `applicationId` final sudahdecided (tidak berubah setelah rilis).
- [ ] `upload-keystore.jks` dibuat, disimpan di tempat aman, tidak di-commit.
- [ ] SHA-1 **debug** terdaftar di OAuth Client Android.
- [ ] SHA-1 **release** terdaftar di OAuth Client Android.
- [ ] SHA-1 **Play App Signing** terdaftar (bila rilis lewat Play Store).
- [ ] OAuth consent screen lengkap; test user ditambahkan (atau app dipublish).
- [ ] Client ID **Web** disalin ke `GOOGLE_WEB_CLIENT_ID` (Flutter) dan
      `GOOGLE_CLIENT_ID` (backend) — nilainya sama.
- [ ] `flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=...` berhasil login.
- [ ] `POST /api/v1/auth/google` mengembalikan JWT access + refresh token.
