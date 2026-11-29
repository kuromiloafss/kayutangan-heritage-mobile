import '../localization/app_language.dart';

/// Formatter tampilan (mata uang, tanggal, waktu) yang sebelumnya diduplikasi
/// di beberapa halaman.
class Formatters {
  const Formatters._();

  static const _monthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// `15000` -> `Rp 15.000`
  static String currency(int amount) {
    final digits = amount.abs().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return '${amount < 0 ? '-' : ''}Rp $digits';
  }

  /// `DateTime(2026, 9, 9)` -> `9 September 2026`
  static String date(DateTime value) {
    final months = AppLanguage.isIndonesian ? _monthsId : _monthsEn;
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  /// `DateTime(2026, 9, 9)` -> `9 Sep 2026`
  static String shortDate(DateTime value) {
    final months = AppLanguage.isIndonesian ? _monthsId : _monthsEn;
    return '${value.day} ${months[value.month - 1].substring(0, 3)} ${value.year}';
  }

  /// `HH:mm` -> `HH.mm` (gaya penulisan waktu Indonesia).
  static String time(String hhmm) => hhmm.replaceAll(':', '.');

  /// Instant -> waktu WIB (UTC+7), tidak tergantung zona waktu perangkat.
  static DateTime toWib(DateTime value) => value.toUtc().add(const Duration(hours: 7));

  /// `29 Nov 2026 10.05` (WIB).
  static String wibDateTime(DateTime value) {
    final w = toWib(value);
    return '${shortDate(w)} ${time(timeOfDay(w.hour, w.minute))}';
  }

  /// `10.05` (WIB).
  static String wibTime(DateTime value) {
    final w = toWib(value);
    return time(timeOfDay(w.hour, w.minute));
  }

  static String timeOfDay(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Format `YYYY-MM-DD` untuk dikirim ke backend (kolom DATE MySQL).
  static String apiDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  /// Waktu relatif singkat untuk ulasan.
  static String relative(DateTime value, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = current.difference(value);
    final isId = AppLanguage.isIndonesian;
    if (diff.inMinutes < 1) return isId ? 'Baru saja' : 'Just now';
    if (diff.inHours < 1) {
      return isId ? '${diff.inMinutes} menit lalu' : '${diff.inMinutes}m ago';
    }
    if (diff.inDays < 1) {
      return isId ? '${diff.inHours} jam lalu' : '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return isId ? '${diff.inDays} hari lalu' : '${diff.inDays}d ago';
    }
    if (diff.inDays < 30) {
      final weeks = diff.inDays ~/ 7;
      return isId ? '$weeks minggu lalu' : '${weeks}w ago';
    }
    return shortDate(value);
  }

  /// Jarak dalam meter -> `120 m` / `1,2 km`.
  static String distance(int meters) {
    if (meters < 1000) return '$meters m';
    final km = (meters / 1000).toStringAsFixed(1);
    return '${AppLanguage.isIndonesian ? km.replaceAll('.', ',') : km} km';
  }
}
