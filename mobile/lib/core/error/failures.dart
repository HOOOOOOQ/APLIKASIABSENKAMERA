/// Failure di lapisan domain — bentuk error yang sudah "ramah" untuk UI.
sealed class Failure {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => '$runtimeType($code): $message';
}

final class ServerFailure extends Failure {
  const ServerFailure(
    super.message, {
    super.code,
    this.statusCode,
  });

  final int? statusCode;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    String message = 'Tidak dapat terhubung ke server. Periksa koneksimu.',
  ]) : super(message, code: 'NETWORK_ERROR');
}

final class AuthFailure extends Failure {
  const AuthFailure(
    super.message, {
    super.code,
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    super.code,
  });
}

final class CacheFailure extends Failure {
  const CacheFailure([
    String message = 'Data lokal tidak tersedia.',
  ]) : super(message, code: 'CACHE_ERROR');
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    String message = 'Terjadi kesalahan tak terduga.',
  ]) : super(message, code: 'UNEXPECTED');
}

/// Kegagalan alur Google Sign-In (dibatalkan / belum dikonfigurasi).
final class GoogleFailure extends Failure {
  const GoogleFailure(
    super.message, {
    super.code,
  });
}
