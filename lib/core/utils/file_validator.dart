/// Hasil validasi file unggahan.
enum FileValidationError { emptyFile, unsupportedFormat, tooLarge }

/// Validasi format & ukuran file gambar sebelum di-upload.
///
/// Catatan keamanan: ini hanya pemeriksaan sisi klien. Backend tetap WAJIB
/// memvalidasi MIME type sebenarnya, ukuran, dan memindai file.
class FileValidator {
  static const allowedImageExtensions = {'jpg', 'jpeg', 'png'};
  static const maxImageBytes = 5 * 1024 * 1024; // 5 MB

  const FileValidator._();

  static String extensionOf(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// Mengembalikan `null` bila valid.
  static FileValidationError? validateImage({
    required String path,
    required int sizeBytes,
    int maxBytes = maxImageBytes,
  }) {
    if (sizeBytes <= 0) return FileValidationError.emptyFile;
    if (!allowedImageExtensions.contains(extensionOf(path))) {
      return FileValidationError.unsupportedFormat;
    }
    if (sizeBytes > maxBytes) return FileValidationError.tooLarge;
    return null;
  }
}
