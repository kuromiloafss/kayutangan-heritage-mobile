import '../entities/review.dart';
import '../repositories/category_repository.dart';

/// Menghapus ulasan milik sendiri. Kepemilikan juga diverifikasi server.
class HapusUlasan {
  final CategoryRepository repository;

  const HapusUlasan({required this.repository});

  static bool bolehHapus(Review review, String? currentUserId) =>
      review.id != null && currentUserId != null && review.userId == currentUserId;

  Future<void> execute({required Review review, required String? currentUserId}) async {
    if (!bolehHapus(review, currentUserId)) {
      throw StateError('Anda hanya dapat menghapus ulasan milik sendiri.');
    }
    await repository.deleteReview(review.id!);
  }
}
