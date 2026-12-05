import 'dart:typed_data';

/// File hasil unduhan dari server (Excel atau PDF).
class ExportFile {
  const ExportFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });

  /// Nama file sesuai header `Content-Disposition`.
  final String name;
  final Uint8List bytes;
  final String mimeType;
}
