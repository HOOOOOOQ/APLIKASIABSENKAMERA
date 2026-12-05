# Aset maskot

Tiga pose maskot chibi SmartAbsen (PNG transparan, 600 px tinggi):

| File | Mood | Dipakai pada |
| --- | --- | --- |
| `mascot_happy.png` | Senang | Splash, login, beranda, empty state chat |
| `mascot_sad.png` | Sedih | Lupa password, akun ditolak, error |
| `mascot_surprised.png` | Terkejut | Onboarding, OTP, layar kunci, empty state |

Dipakai oleh `MascotWidget` (`lib/core/widgets/mascot_widget.dart`). Bila aset
gagal dimuat, widget otomatis menggambar wajah chibi sederhana sebagai
pengganti, sehingga aplikasi tetap berjalan.

## Mengganti maskot

1. Siapkan PNG dengan **background transparan** (bukan putih).
2. Nama file harus tetap `mascot_<mood>.png`.
3. Resolusi yang disarankan: tinggi 600–1024 px, lebar proporsional.
4. Jalankan `flutter pub get` (atau hot restart) agar aset baru terbaca.

## Asal aset

Gambar dibuat khusus untuk proyek ini dengan bantuan generator gambar AI
(lihat riwayat commit). Gaya: chibi manga dengan garis tinta tebal dan sedikit
aksen screentone. Bebas digunakan dan dimodifikasi di dalam proyek ini.
