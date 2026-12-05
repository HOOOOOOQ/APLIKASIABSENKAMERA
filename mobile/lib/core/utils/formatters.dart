import 'package:intl/intl.dart';

/// Pemformatan tanggal/waktu yang aman untuk semua locale.
class Formatters {
  Formatters._();

  /// Format YYYY-MM-DD (dipakai sebagai parameter tanggal di API).
  static String isoDate(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Contoh (id): "Jumat, 5 Desember 2026".
  static String date(DateTime value, String locale) =>
      _format('EEEE, d MMMM y', value, locale);

  /// Contoh (id): "5 Des 2026".
  static String shortDate(DateTime value, String locale) =>
      _format('d MMM y', value, locale);

  /// Contoh: "5 Des 2026 • 07:15".
  static String dateTime(DateTime value, String locale) =>
      _format('d MMM y • HH:mm', value, locale);

  /// Waktu relatif sederhana: "Baru saja", "5 menit lalu", "2 jam lalu".
  static String relative(
    DateTime value, {
    required String locale,
    required String justNow,
  }) {
    final diff = DateTime.now().difference(value);
    final isEn = locale == 'en';
    if (diff.inMinutes < 1) return justNow;
    if (diff.inHours < 1) {
      return isEn ? '${diff.inMinutes} min ago' : '${diff.inMinutes} menit lalu';
    }
    if (diff.inDays < 1) {
      return isEn ? '${diff.inHours} h ago' : '${diff.inHours} jam lalu';
    }
    return dateTime(value, locale);
  }

  static String _format(String pattern, DateTime value, String locale) {
    try {
      return DateFormat(pattern, locale).format(value);
    } on Object {
      // Data simbol locale belum diinisialisasi (mis. saat unit test).
      return DateFormat(pattern, 'en').format(value);
    }
  }
}
