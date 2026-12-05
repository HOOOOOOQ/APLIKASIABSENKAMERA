import 'package:dio/dio.dart';

import '../error/exceptions.dart';

/// Mengubah [DioException] menjadi [AppException] yang mudah dipetakan ke Failure.
AppException mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const NetworkException('Koneksi ke server terlalu lama.');
    case DioExceptionType.connectionError:
      return const NetworkException();
    case DioExceptionType.cancel:
      return const NetworkException('Permintaan dibatalkan.');
    case DioExceptionType.badCertificate:
      return const ServerException(
        'Sertifikat keamanan server tidak valid.',
        code: 'BAD_CERTIFICATE',
      );
    case DioExceptionType.badResponse:
      return _fromResponse(error.response);
    case DioExceptionType.unknown:
      return const NetworkException();
  }
}

AppException _fromResponse(Response<dynamic>? response) {
  final statusCode = response?.statusCode ?? 0;
  final body = response?.data;
  var message = 'Terjadi kesalahan pada server.';
  String? code;

  if (body is Map) {
    final error = body['error'];
    if (error is Map) {
      if (error['message'] is String) message = error['message'] as String;
      if (error['code'] is String) code = error['code'] as String;
    } else if (body['message'] is String) {
      message = body['message'] as String;
    }
  }

  if (statusCode == 401) return UnauthorizedException(message);
  if (statusCode == 400 || statusCode == 422) {
    return ValidationException(message, code: code);
  }
  return ServerException(message, code: code, statusCode: statusCode);
}
