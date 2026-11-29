import '../entities/foto_lampiran.dart';
import '../entities/review.dart';
import '../repositories/category_repository.dart';

class TambahUlasan {
  static const minCommentLength = 5;
  static const maxCommentLength = 500;

  /// Sama dengan batas Backend Utama.
  static const maxPhotos = 5;
  static const maxPhotoBytes = 5 * 1024 * 1024;

  final CategoryRepository repository;
  final DateTime Function() clock;

  const TambahUlasan({required this.repository, this.clock = DateTime.now});

  /// Pesan error untuk satu foto, null bila valid.
  static String? validatePhoto(FotoLampiran photo) {
    if (photo.sizeBytes == 0) return '${photo.name}: file kosong.';
    if (photo.format == null) return '${photo.name}: format harus JPG, PNG, atau WEBP.';
    if (photo.sizeBytes > maxPhotoBytes) {
      return '${photo.name}: ukuran melebihi ${maxPhotoBytes ~/ (1024 * 1024)} MB.';
    }
    return null;
  }

  Future<Review> execute({
    required String placeId,
    required String userName,
    required double rating,
    required String comment,
    List<FotoLampiran> photos = const [],
  }) async {
    final trimmedComment = comment.trim();
    if (userName.trim().isEmpty || trimmedComment.isEmpty) {
      throw ArgumentError('Nama dan ulasan wajib diisi');
    }
    if (trimmedComment.length < minCommentLength) {
      throw ArgumentError('Ulasan minimal $minCommentLength karakter');
    }
    if (trimmedComment.length > maxCommentLength) {
      throw ArgumentError('Ulasan maksimal $maxCommentLength karakter');
    }
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating harus antara 1 sampai 5');
    }
    if (photos.length > maxPhotos) {
      throw ArgumentError('Maksimal $maxPhotos foto per ulasan');
    }
    for (final photo in photos) {
      final error = validatePhoto(photo);
      if (error != null) throw ArgumentError(error);
    }
    if (await repository.getPlaceById(placeId) == null) {
      throw StateError('Tempat tidak ditemukan');
    }

    final review = Review(
      userName: userName.trim(),
      rating: rating,
      createdAt: clock(),
      comment: trimmedComment,
    );
    await repository.addReview(placeId, review, photos: photos);
    return review;
  }
}
