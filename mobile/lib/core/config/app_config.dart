/// Konfigurasi aplikasi.
///
/// Semua nilai dibaca dari `--dart-define` sehingga tidak ada secret yang
/// di-hardcode. Contoh menjalankan lokal:
///
/// ```bash
/// flutter run \
///   --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1 \
///   --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
/// ```
class AppConfig {
  AppConfig._();

  /// Base URL API backend (sudah termasuk prefix `/api/v1`).
  ///
  /// Default `10.0.2.2` adalah alamat host dari sudut pandang Android Emulator.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api/v1',
  );

  /// OAuth Client ID tipe **Web** dari Google Cloud Console.
  /// Dipakai sebagai `serverClientId` saat inisialisasi GoogleSignIn dan
  /// diverifikasi oleh backend (`GOOGLE_CLIENT_ID`).
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// True bila konfigurasi Google Sign-In sudah tersedia.
  static bool get isGoogleSignInConfigured => googleWebClientId.isNotEmpty;
}
