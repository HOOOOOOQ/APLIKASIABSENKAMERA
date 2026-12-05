/// Satu baris yang gagal saat impor.
class ImportRowError {
  const ImportRowError({required this.row, required this.message});

  /// Nomor baris pada file Excel (1 = header).
  final int row;
  final String message;
}

/// Ringkasan hasil impor akun dari file Excel.
class ImportSummary {
  const ImportSummary({
    required this.total,
    required this.created,
    required this.updated,
    required this.failed,
    this.errors = const <ImportRowError>[],
  });

  final int total;
  final int created;
  final int updated;
  final int failed;
  final List<ImportRowError> errors;
}
