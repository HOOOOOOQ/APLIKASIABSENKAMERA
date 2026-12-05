import 'exceptions.dart';
import 'failures.dart';

/// Hasil operasi repository: berhasil ([Success]) atau gagal ([FailureResult]).
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;

  T? get dataOrNull => switch (this) {
        Success<T>(:final data) => data,
        FailureResult<T>() => null,
      };

  Failure? get failureOrNull => switch (this) {
        Success<T>() => null,
        FailureResult<T>(:final failure) => failure,
      };
}

final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;
}

/// Mengubah exception lapisan data menjadi failure lapisan domain.
Failure mapExceptionToFailure(Object error) {
  return switch (error) {
    NetworkException(:final message) => NetworkFailure(message),
    UnauthorizedException(:final message, :final code) =>
      AuthFailure(message, code: code),
    ValidationException(:final message, :final code) =>
      ValidationFailure(message, code: code),
    CacheException(:final message) => CacheFailure(message),
    ServerException(:final message, :final code, :final statusCode) =>
      ServerFailure(message, code: code, statusCode: statusCode),
    AppException(:final message, :final code) => ServerFailure(message, code: code),
    _ => UnexpectedFailure('Terjadi kesalahan tak terduga: $error'),
  };
}
