import 'dart:convert';

import 'package:dio/dio.dart';

import '../error/exceptions.dart';

/// Mengubah [DioException] menjadi [AppException] yang mudah dipetakan ke Failure.
AppException mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const NetworkException('Koneksi ke server terlalu lama.');
    case DioExceptionType.cancel:
      return const NetworkException('Permintaan dibatalkan.');
    case DioExceptionType.badCertificate:
      return const ServerException(
        'Sertifikat keamanan server tidak valid.',
        code: 'BAD_CERTIFICATE',
      );
    case DioExceptionType.badResponse:
      return _fromResponse(error.response);
    default:
      // connectionError, unknown, transformTimeout, dan tipe baru di masa depan.
      return const NetworkException();
  }
}

AppException _fromResponse(Response<dynamic>? response) {
  final statusCode = response?.statusCode ?? 0;
  var body = response?.data;
  // Unduhan biner (ResponseType.bytes) tetap membawa amplop error JSON.
  if (body is List<int>) {
    try {
      body = jsonDecode(utf8.decode(body));
    } on Object catch (_) {
      // Biarkan body apa adanya; pesan bawaan yang dipakai.
    }
  }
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
