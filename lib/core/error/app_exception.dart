/// Hierarki exception aplikasi yang dipakai lintas layer (network, storage,
/// device). Pesan teknis hanya disimpan di [debugMessage] dan TIDAK pernah
/// ditampilkan ke pengguna; pesan untuk pengguna dibuat oleh `ErrorMapper`.
sealed class AppException implements Exception {
  /// Pesan aman dari server yang boleh ditampilkan (misal validasi 4xx).
  final String? userMessage;

  /// Detail teknis untuk log debug saja.
  final String? debugMessage;

  const AppException({this.userMessage, this.debugMessage});

  @override
  String toString() => '$runtimeType(${debugMessage ?? userMessage ?? ''})';
}

/// Tidak ada koneksi / host tidak dapat dihubungi.
class NetworkException extends AppException {
  const NetworkException({super.debugMessage});
}

/// Request melebihi batas waktu.
class RequestTimeoutException extends AppException {
  const RequestTimeoutException({super.debugMessage});
}

/// 401 - sesi tidak valid / kedaluwarsa.
class UnauthorizedException extends AppException {
  const UnauthorizedException({super.userMessage, super.debugMessage});
}

/// 403 - tidak memiliki hak akses.
class ForbiddenException extends AppException {
  const ForbiddenException({super.userMessage, super.debugMessage});
}

/// 404 - data tidak ditemukan.
class NotFoundException extends AppException {
  const NotFoundException({super.userMessage, super.debugMessage});
}

/// 400/409/422 - input ditolak server.
class ValidationException extends AppException {
  const ValidationException({super.userMessage, super.debugMessage});
}

/// 5xx - kesalahan server. Pesan server TIDAK diteruskan ke pengguna karena
/// bisa berisi detail internal (misal pesan SQL).
class ServerException extends AppException {
  final int? statusCode;

  const ServerException({this.statusCode, super.userMessage, super.debugMessage});
}

/// Respons tidak sesuai format yang diharapkan.
class ParsingException extends AppException {
  const ParsingException({super.debugMessage});
}

/// Izin perangkat (kamera, lokasi, notifikasi) ditolak.
class PermissionDeniedException extends AppException {
  final bool permanentlyDenied;

  const PermissionDeniedException({
    this.permanentlyDenied = false,
    super.debugMessage,
  });
}

/// Fitur bergantung pada konfigurasi eksternal yang belum tersedia.
class FeatureUnavailableException extends AppException {
  const FeatureUnavailableException({super.userMessage, super.debugMessage});
}
