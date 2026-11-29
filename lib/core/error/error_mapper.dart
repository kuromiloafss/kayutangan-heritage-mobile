import '../localization/app_language.dart';
import '../utils/app_logger.dart';
import 'app_exception.dart';

/// Mengubah error apa pun menjadi pesan yang aman & ramah untuk pengguna.
class ErrorMapper {
  const ErrorMapper._();

  static String toMessage(Object error) {
    final isId = AppLanguage.isIndonesian;

    if (error is AppException) {
      switch (error) {
        case NetworkException():
          return isId
              ? 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.'
              : 'Unable to reach the server. Please check your connection.';
        case RequestTimeoutException():
          return isId
              ? 'Permintaan terlalu lama. Silakan coba lagi.'
              : 'The request timed out. Please try again.';
        case UnauthorizedException():
          return error.userMessage ??
              (isId
                  ? 'Sesi Anda berakhir. Silakan masuk kembali.'
                  : 'Your session has expired. Please log in again.');
        case ForbiddenException():
          return error.userMessage ??
              (isId
                  ? 'Anda tidak memiliki akses ke fitur ini.'
                  : 'You do not have access to this feature.');
        case NotFoundException():
          return error.userMessage ??
              (isId ? 'Data tidak ditemukan.' : 'Data not found.');
        case ValidationException():
          return error.userMessage ??
              (isId ? 'Data yang dikirim tidak valid.' : 'Invalid data.');
        case ServerException():
          return error.userMessage ??
              (isId
              ? 'Terjadi gangguan pada server. Silakan coba beberapa saat lagi.'
              : 'Server error. Please try again later.');
        case ParsingException():
          return isId
              ? 'Respons server tidak dapat dibaca.'
              : 'Unable to read the server response.';
        case PermissionDeniedException():
          return isId ? 'Izin perangkat ditolak.' : 'Device permission denied.';
        case FeatureUnavailableException():
          return error.userMessage ??
              (isId
                  ? 'Fitur ini belum tersedia.'
                  : 'This feature is not available yet.');
      }
    }

    // Validasi domain memakai ArgumentError / StateError dengan pesan aman.
    if (error is ArgumentError) {
      final message = error.message;
      if (message is String && message.isNotEmpty) return message;
    }
    if (error is StateError && error.message.isNotEmpty) {
      return error.message;
    }

    AppLogger.error('Unhandled error', error);
    return isId
        ? 'Terjadi kesalahan. Silakan coba lagi.'
        : 'Something went wrong. Please try again.';
  }
}
