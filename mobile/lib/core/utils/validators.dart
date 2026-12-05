/// Kumpulan validator form. Pesan error diberikan dari luar (L10n) supaya
/// validator tetap murni dan mudah diuji.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{9,15}$');
  static final RegExp _digitsRegex = RegExp(r'^[0-9]+$');
  static final RegExp _hasLetter = RegExp(r'[A-Za-z]');
  static final RegExp _hasDigit = RegExp(r'[0-9]');

  static String? required(String? value, {required String message}) =>
      (value == null || value.trim().isEmpty) ? message : null;

  static String? email(
    String? value, {
    required String emptyMessage,
    required String invalidMessage,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return emptyMessage;
    return _emailRegex.hasMatch(v) ? null : invalidMessage;
  }

  static String? password(
    String? value, {
    required String emptyMessage,
    required String tooShortMessage,
    required String weakMessage,
  }) {
    final v = value ?? '';
    if (v.isEmpty) return emptyMessage;
    if (v.length < 8) return tooShortMessage;
    if (!_hasLetter.hasMatch(v) || !_hasDigit.hasMatch(v)) return weakMessage;
    return null;
  }

  static String? confirmPassword(
    String? value,
    String password, {
    required String emptyMessage,
    required String mismatchMessage,
  }) {
    final v = value ?? '';
    if (v.isEmpty) return emptyMessage;
    return v == password ? null : mismatchMessage;
  }

  static String? phone(
    String? value, {
    required String emptyMessage,
    required String invalidMessage,
  }) {
    final v = (value ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (v.isEmpty) return emptyMessage;
    return _phoneRegex.hasMatch(v) ? null : invalidMessage;
  }

  static String? otp(String? value, {required String message}) {
    final v = value ?? '';
    return (v.length == 6 && _digitsRegex.hasMatch(v)) ? null : message;
  }

  static String? pin(String? value, {required String message}) {
    final v = value ?? '';
    return (v.length == 6 && _digitsRegex.hasMatch(v)) ? null : message;
  }

  /// NIS/NIP: 5-20 digit angka.
  static String? idNumber(
    String? value, {
    required String emptyMessage,
    required String invalidMessage,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return emptyMessage;
    return (v.length >= 5 && v.length <= 20 && _digitsRegex.hasMatch(v))
        ? null
        : invalidMessage;
  }
}
