import '../error/app_exception.dart';

/// Pembaca format respons standar backend:
/// `{ "success": true, "message": "...", "data": ... }`.
///
/// Status HTTP non-2xx sudah diubah menjadi [AppException] oleh `ApiClient`;
/// kelas ini hanya memvalidasi bentuk respons sukses.
class ApiResponse {
  const ApiResponse._();

  static Map<String, dynamic> _envelope(Object? json) {
    if (json is! Map || json['success'] != true) {
      throw const ParsingException(debugMessage: 'Unexpected response envelope');
    }
    return json.cast<String, dynamic>();
  }

  /// `data` berupa objek.
  static Map<String, dynamic> object(Object? json) {
    final data = _envelope(json)['data'];
    if (data is! Map) {
      throw const ParsingException(debugMessage: 'Expected object data');
    }
    return data.cast<String, dynamic>();
  }

  /// `data` berupa array objek.
  static List<Map<String, dynamic>> list(Object? json) {
    final data = _envelope(json)['data'];
    if (data is! List) {
      throw const ParsingException(debugMessage: 'Expected list data');
    }
    return [
      for (final item in data)
        if (item is Map) item.cast<String, dynamic>(),
    ];
  }

  /// Hanya memastikan respons sukses (data boleh null).
  static void ensureSuccess(Object? json) => _envelope(json);
}

/// Helper parsing nilai JSON yang longgar tipe (angka bisa datang sebagai
/// string, dsb.) tanpa melempar error tak tertangani.
class Json {
  const Json._();

  static String string(Object? value, [String fallback = '']) =>
      value == null ? fallback : value.toString();

  static String? stringOrNull(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static int integer(Object? value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? double.tryParse('$value')?.toInt() ?? fallback;
  }

  static double? decimal(Object? value) {
    if (value is num) return value.toDouble();
    return value == null ? null : double.tryParse('$value');
  }

  /// `YYYY-MM-DD` atau ISO-8601 → waktu lokal.
  static DateTime? date(Object? value) {
    final text = stringOrNull(value);
    if (text == null) return null;
    return DateTime.tryParse(text)?.toLocal();
  }

  /// `YYYY-MM-DD` → tanggal kalender (tanpa pergeseran zona waktu).
  static DateTime? calendarDate(Object? value) {
    final text = stringOrNull(value);
    if (text == null || text.length < 10) return null;
    final parsed = DateTime.tryParse(text.substring(0, 10));
    return parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
  }
}
