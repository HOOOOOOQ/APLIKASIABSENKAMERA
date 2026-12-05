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
    super.message = 'Tidak dapat terhubung ke server. Periksa koneksimu.',
  ]) : super(code: 'NETWORK_ERROR');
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
    super.message = 'Data lokal tidak tersedia.',
  ]) : super(code: 'CACHE_ERROR');
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'Terjadi kesalahan tak terduga.',
  ]) : super(code: 'UNEXPECTED');
}

/// Kegagalan alur Google Sign-In (dibatalkan / belum dikonfigurasi).
final class GoogleFailure extends Failure {
  const GoogleFailure(
    super.message, {
    super.code,
  });
}
