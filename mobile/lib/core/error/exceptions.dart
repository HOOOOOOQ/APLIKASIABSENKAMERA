/// Exception di lapisan data. Akan dipetakan menjadi [Failure] di repository.
class AppException implements Exception {
  const AppException(
    this.message, {
    this.code,
    this.statusCode,
  });

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => 'AppException($code, $statusCode): $message';
}

/// Server mengembalikan respons error (4xx/5xx).
class ServerException extends AppException {
  const ServerException(
    super.message, {
    super.code,
    super.statusCode,
  });
}

/// Gagal terhubung ke server (timeout, offline, DNS).
class NetworkException extends AppException {
  const NetworkException([
    String message = 'Tidak dapat terhubung ke server. Periksa koneksimu.',
  ]) : super(message, code: 'NETWORK_ERROR');
}

/// Token tidak valid / sesi berakhir.
class UnauthorizedException extends AppException {
  const UnauthorizedException([
    String message = 'Sesi berakhir. Silakan masuk kembali.',
  ]) : super(message, code: 'UNAUTHORIZED', statusCode: 401);
}

/// Data yang dikirim tidak valid (400/422).
class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code,
  }) : super(statusCode: 400);
}

/// Gagal membaca data lokal.
class CacheException extends AppException {
  const CacheException([
    String message = 'Data lokal tidak tersedia.',
  ]) : super(message, code: 'CACHE_ERROR');
}
