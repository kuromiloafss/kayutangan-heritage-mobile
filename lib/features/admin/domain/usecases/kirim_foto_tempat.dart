import '../../../../core/utils/file_validator.dart';
import '../entities/place_photo_submission.dart';
import '../repositories/place_photo_repository.dart';

class KirimFotoTempat {
  static const maxNoteLength = 200;

  final PlacePhotoRepository repository;

  const KirimFotoTempat({required this.repository});

  Future<void> execute({
    required bool isAdmin,
    required PlacePhotoSubmission submission,
  }) async {
    // Lapisan pertahanan kedua di sisi klien; otorisasi final tetap di backend.
    if (!isAdmin) {
      throw StateError('Fitur ini hanya untuk admin.');
    }
    if (submission.placeId.trim().isEmpty) {
      throw ArgumentError('Pilih tempat wisata terlebih dahulu.');
    }
    final validation = FileValidator.validateImage(
      path: submission.localPath,
      sizeBytes: submission.sizeBytes,
    );
    switch (validation) {
      case FileValidationError.emptyFile:
        throw ArgumentError('File foto kosong.');
      case FileValidationError.unsupportedFormat:
        throw ArgumentError('Format foto harus JPG atau PNG.');
      case FileValidationError.tooLarge:
        throw ArgumentError('Ukuran foto maksimal 5 MB.');
      case null:
        break;
    }
    if (submission.note.length > maxNoteLength) {
      throw ArgumentError('Catatan maksimal $maxNoteLength karakter.');
    }
    await repository.submit(submission);
  }
}
