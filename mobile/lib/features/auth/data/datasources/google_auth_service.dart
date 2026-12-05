import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/error/exceptions.dart';

/// Error khusus alur Google Sign-In.
class GoogleAuthException extends AppException {
  const GoogleAuthException(super.message, {super.code});

  static const notConfigured = GoogleAuthException(
    'Google Sign-In belum dikonfigurasi (GOOGLE_WEB_CLIENT_ID kosong).',
    code: 'GOOGLE_NOT_CONFIGURED',
  );
}

/// Pembungkus tipis google_sign_in. Hanya mengambil idToken — verifikasi
/// dilakukan backend dengan google-auth-library.
class GoogleAuthService {
  GoogleAuthService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;

  // `GoogleSignIn.instance` adalah singleton: initialize() hanya boleh dipanggil
  // satu kali untuk seluruh aplikasi, bukan sekali per instance service.
  static bool _globalInitialized = false;

  Future<void> initialize() async {
    if (_globalInitialized || !AppConfig.isGoogleSignInConfigured) return;
    await _googleSignIn.initialize(
      serverClientId: AppConfig.googleWebClientId,
    );
    _globalInitialized = true;
  }

  /// Mengembalikan idToken, atau `null` bila pengguna membatalkan dialog.
  Future<String?> signInAndGetIdToken() async {
    if (!AppConfig.isGoogleSignInConfigured) {
      throw GoogleAuthException.notConfigured;
    }
    await initialize();
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleAuthException(
          'idToken Google tidak tersedia. Periksa konfigurasi serverClientId.',
          code: 'GOOGLE_NO_ID_TOKEN',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw GoogleAuthException(
        e.description ?? 'Login Google gagal.',
        code: e.code.name,
      );
    }
  }

  Future<void> signOut() async {
    if (!_globalInitialized) return;
    await _googleSignIn.signOut();
  }
}
