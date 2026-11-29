import '../../domain/entities/foto_lampiran.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/category_repository.dart';
import '../mock/category_mock_data.dart';

/// Repository mock (in-memory) untuk katalog wisata.
/// Ganti dengan implementasi API saat kontrak endpoint katalog sudah final.
class CategoryRepositoryMemory implements CategoryRepository {
  static const reviewsCategoryId = 'reviews';

  final Map<String, List<Review>> _reviews = {};
  final DateTime Function() _clock;

  CategoryRepositoryMemory({this._clock = DateTime.now});

  @override
  Future<List<Kategori>> getCategories({bool homeOnly = false}) async {
    final categories = homeOnly
        ? CategoryMockData.categories.where((c) => c.tampilDiBeranda)
        : CategoryMockData.categories;
    return List.unmodifiable(categories);
  }

  @override
  Future<List<Place>> getPlacesByCategory(String categoryId) async {
    // Kategori "Ulasan" menampilkan seluruh tempat, rating tertinggi dulu.
    if (categoryId == reviewsCategoryId) {
      final sorted = List<Place>.from(CategoryMockData.places)
        ..sort((a, b) => b.initialRating.compareTo(a.initialRating));
      return List.unmodifiable(sorted);
    }
    return List.unmodifiable(
      CategoryMockData.places.where((place) => place.categoryKey == categoryId),
    );
  }

  @override
  Future<List<Place>> getTourPlaces() async {
    return List.unmodifiable(
      CategoryMockData.places.where(
        (place) => place.latitude != null && place.longitude != null,
      ),
    );
  }

  @override
  Future<Place?> getPlaceById(String placeId) async {
    for (final place in CategoryMockData.places) {
      if (place.id == placeId) return place;
    }
    return null;
  }

  @override
  Future<List<Review>> getReviews(String placeId) async {
    return List.unmodifiable(_reviewsFor(placeId));
  }

  /// Mode mock: foto tidak diunggah ke mana pun (hanya dihitung).
  @override
  Future<void> addReview(String placeId, Review review, {List<FotoLampiran> photos = const []}) async {
    final stored = Review(
      id: 'mock-${_clock().microsecondsSinceEpoch}',
      userId: review.userId,
      userName: review.userName,
      rating: review.rating,
      createdAt: review.createdAt,
      comment: review.comment,
    );
    final placeReviews = List<Review>.from(_reviewsFor(placeId))..insert(0, stored);
    _reviews[placeId] = placeReviews;
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    for (final entry in _reviews.entries) {
      entry.value.removeWhere((review) => review.id == reviewId);
    }
  }

  List<Review> _reviewsFor(String placeId) =>
      _reviews[placeId] ??= CategoryMockData.initialReviews(_clock());
}
