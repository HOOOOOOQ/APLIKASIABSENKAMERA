import 'dart:typed_data';

import '../../domain/entities/export_file.dart';
import '../../domain/entities/import_summary.dart';
import 'admin_models.dart';

/// Nama file dari header `Content-Disposition` (`filename="..."` / `filename=...`).
String fileNameFromDisposition(String? disposition, String fallback) {
  if (disposition == null || disposition.isEmpty) return fallback;
  final quoted = RegExp(
    r'''filename\*?=(?:UTF-8'')?"?([^";]+)"?''',
    caseSensitive: false,
  ).firstMatch(disposition);
  final raw = quoted?.group(1)?.trim();
  if (raw == null || raw.isEmpty) return fallback;
  try {
    return Uri.decodeComponent(raw);
  } on Object catch (_) {
    // Nama file tidak terenkode dengan benar; pakai apa adanya.
    return raw;
  }
}

/// Tipe MIME dari header `Content-Type` (tanpa parameter charset).
String mimeFromContentType(String? contentType, String fallback) {
  if (contentType == null || contentType.isEmpty) return fallback;
  final value = contentType.split(';').first.trim();
  return value.isEmpty ? fallback : value;
}

ExportFile exportFileFromResponse({
  required Uint8List bytes,
  required String fallbackName,
  String? contentType,
  String? contentDisposition,
}) {
  return ExportFile(
    name: fileNameFromDisposition(contentDisposition, fallbackName),
    bytes: bytes,
    mimeType: mimeFromContentType(contentType, _mimeFromName(fallbackName)),
  );
}

String _mimeFromName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.xlsx')) {
    return 'application/vnd.openxmlformats-officedocument'
        '.spreadsheetml.sheet';
  }
  return 'application/octet-stream';
}

ImportSummary importSummaryFromJson(Map<String, dynamic> json) {
  final rawErrors = json['errors'];
  return ImportSummary(
    total: readInt(json['total']),
    created: readInt(json['created']),
    updated: readInt(json['updated']),
    failed: readInt(json['failed']),
    errors: rawErrors is List
        ? rawErrors.whereType<Map>().map((error) {
            return ImportRowError(
              row: readInt(error['row']),
              message: error['message']?.toString() ?? '',
            );
          }).toList()
        : const <ImportRowError>[],
  );
}
