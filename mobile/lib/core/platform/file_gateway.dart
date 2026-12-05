import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// File spreadsheet yang dipilih pengguna.
class PickedSpreadsheet {
  const PickedSpreadsheet({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Gerbang ke dialog pilih file dan lembar berbagi milik sistem.
///
/// Dipisah dari halaman supaya bisa diganti dengan fake saat pengujian
/// (plugin `file_selector`/`share_plus` tidak tersedia di widget test).
abstract class FileGateway {
  /// Memilih satu file `.xlsx`; `null` bila pengguna membatalkan.
  Future<PickedSpreadsheet?> pickSpreadsheet();

  /// Membagikan file hasil unduhan agar bisa disimpan pengguna.
  /// Mengembalikan `false` bila pengguna menutup lembah berbagi tanpa memilih.
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String? mimeType,
  });
}

/// Implementasi berbasis plugin: `openFile` (SAF) & `SharePlus`.
class PlatformFileGateway implements FileGateway {
  const PlatformFileGateway();

  static const String xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  @override
  Future<PickedSpreadsheet?> pickSpreadsheet() async {
    const group = XTypeGroup(
      label: 'Excel',
      extensions: <String>['xlsx'],
      mimeTypes: <String>[xlsxMime],
    );
    final file = await openFile(acceptedTypeGroups: <XTypeGroup>[group]);
    if (file == null) return null;
    return PickedSpreadsheet(name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String? mimeType,
  }) async {
    final file = XFile.fromData(
      bytes,
      name: name,
      mimeType: mimeType ?? 'application/octet-stream',
    );
    final result = await SharePlus.instance.share(
      ShareParams(files: <XFile>[file], fileNameOverrides: <String>[name]),
    );
    return result.status != ShareResultStatus.dismissed;
  }
}

final fileGatewayProvider =
    Provider<FileGateway>((ref) => const PlatformFileGateway());
