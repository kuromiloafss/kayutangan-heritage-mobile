import '../entities/foto_lampiran.dart';
import '../entities/kategori.dart';
import '../entities/place.dart';
import '../entities/review.dart';

/// Kontrak sumber data katalog wisata. Implementasi mock & API dapat
/// dipertukarkan tanpa mengubah use case / ViewModel.
abstract class CategoryRepository {
  Future<List<Kategori>> getCategories({bool homeOnly = false});

  Future<List<Place>> getPlacesByCategory(String categoryId);

  Future<List<Place>> getTourPlaces();

  Future<Place?> getPlaceById(String placeId);

  Future<List<Review>> getReviews(String placeId);

  /// Mengirim ulasan beserta foto (opsional). Gagal = tidak ada yang
  /// tersimpan, sehingga teks ulasan di form tetap bisa dikirim ulang.
  Future<void> addReview(String placeId, Review review, {List<FotoLampiran> photos = const []});

  /// Menghapus ulasan milik pengguna sendiri (diverifikasi server).
  Future<void> deleteReview(String reviewId);
}
