import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absen/core/error/exceptions.dart';
import 'package:smart_absen/core/network/dio_error_mapper.dart';
import 'package:smart_absen/features/admin/data/models/spreadsheet_models.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

void main() {
  group('fileNameFromDisposition', () {
    test('membaca nama file yang diapit tanda kutip', () {
      expect(
        fileNameFromDisposition(
          'attachment; filename="pengguna-20261205.xlsx"',
          'pengguna.xlsx',
        ),
        'pengguna-20261205.xlsx',
      );
    });

    test('membaca nama file tanpa tanda kutip', () {
      expect(
        fileNameFromDisposition('attachment; filename=laporan.pdf', 'x.xlsx'),
        'laporan.pdf',
      );
    });

    test('mendekode nama file berformat RFC 5987', () {
      expect(
        fileNameFromDisposition(
          "attachment; filename*=UTF-8''laporan%20absensi.xlsx",
          'x.xlsx',
        ),
        'laporan absensi.xlsx',
      );
    });

    test('memakai nama bawaan bila header kosong atau tidak valid', () {
      expect(fileNameFromDisposition(null, 'pengguna.xlsx'), 'pengguna.xlsx');
      expect(fileNameFromDisposition('', 'pengguna.xlsx'), 'pengguna.xlsx');
      expect(
        fileNameFromDisposition('attachment', 'pengguna.xlsx'),
        'pengguna.xlsx',
      );
      expect(
        fileNameFromDisposition(
          "attachment; filename*=UTF-8''%E0%A4%A",
          'pengguna.xlsx',
        ),
        '%E0%A4%A',
      );
    });
  });

  group('mimeFromContentType', () {
    test('membuang parameter charset', () {
      expect(
        mimeFromContentType('$_xlsxMime; charset=utf-8', 'x'),
        _xlsxMime,
      );
    });

    test('memakai tipe bawaan bila header kosong', () {
      expect(mimeFromContentType(null, 'application/pdf'), 'application/pdf');
      expect(mimeFromContentType('  ', 'application/pdf'), 'application/pdf');
    });
  });

  group('exportFileFromResponse', () {
    test('menggabungkan bytes dengan header respons', () {
      final bytes = Uint8List.fromList(const <int>[80, 75, 3, 4]);
      final file = exportFileFromResponse(
        bytes: bytes,
        fallbackName: 'pengguna.xlsx',
        contentType: '$_xlsxMime; charset=utf-8',
        contentDisposition: 'attachment; filename="pengguna-20261205.xlsx"',
      );

      expect(file.name, 'pengguna-20261205.xlsx');
      expect(file.mimeType, _xlsxMime);
      expect(file.bytes, bytes);
    });

    test('menebak tipe dari ekstensi bila header tidak ada', () {
      final pdf = exportFileFromResponse(
        bytes: Uint8List(0),
        fallbackName: 'laporan-absensi.pdf',
      );
      final xlsx = exportFileFromResponse(
        bytes: Uint8List(0),
        fallbackName: 'pengguna.xlsx',
      );
      final other = exportFileFromResponse(
        bytes: Uint8List(0),
        fallbackName: 'data.bin',
      );

      expect(pdf.mimeType, 'application/pdf');
      expect(xlsx.mimeType, _xlsxMime);
      expect(other.mimeType, 'application/octet-stream');
    });
  });

  group('importSummaryFromJson', () {
    test('membaca ringkasan beserta daftar error', () {
      final summary = importSummaryFromJson(<String, dynamic>{
        'total': 3,
        'created': 1,
        'updated': 1,
        'failed': 1,
        'errors': <Map<String, dynamic>>[
          <String, dynamic>{'row': 4, 'message': 'Email tidak valid'},
          <String, dynamic>{'row': '7', 'message': 'Role tidak dikenal'},
        ],
      });

      expect(summary.total, 3);
      expect(summary.created, 1);
      expect(summary.updated, 1);
      expect(summary.failed, 1);
      expect(summary.errors.length, 2);
      expect(summary.errors.first.row, 4);
      expect(summary.errors.first.message, 'Email tidak valid');
      expect(summary.errors.last.row, 7);
    });

    test('aman terhadap respons kosong atau error yang tidak berbentuk', () {
      final empty = importSummaryFromJson(<String, dynamic>{});
      final weird = importSummaryFromJson(<String, dynamic>{
        'total': '5',
        'errors': 'bukan daftar',
      });

      expect(empty.total, 0);
      expect(empty.errors, isEmpty);
      expect(weird.total, 5);
      expect(weird.errors, isEmpty);
    });

    test('mengabaikan entri error yang bukan objek', () {
      final summary = importSummaryFromJson(<String, dynamic>{
        'errors': <dynamic>[
          'bukan objek',
          <String, dynamic>{'row': 2},
        ],
      });

      expect(summary.errors.length, 1);
      expect(summary.errors.single.row, 2);
      expect(summary.errors.single.message, '');
    });
  });

  test('mapDioException membaca amplop error dari body biner', () {
    final options = RequestOptions(path: '/users/export');
    final body = utf8.encode(
      jsonEncode(<String, dynamic>{
        'success': false,
        'error': <String, dynamic>{
          'code': 'FORBIDDEN',
          'message': 'Akses ditolak',
        },
      }),
    );

    final exception = mapDioException(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<List<int>>(
          requestOptions: options,
          statusCode: 403,
          data: body,
        ),
      ),
    );

    expect(exception, isA<ServerException>());
    expect(exception.message, 'Akses ditolak');
    expect(exception.code, 'FORBIDDEN');
    expect(exception.statusCode, 403);
  });
}
