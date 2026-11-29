import 'package:http/http.dart' as http;

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/foto_lampiran.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/category_repository.dart';
import '../models/catalog_model.dart';

/// Katalog wisata dari backend utama.
class CategoryRepositoryApi implements CategoryRepository {
  /// Kategori virtual "Ulasan" (semua tempat, rating tertinggi dulu) —
  /// sama dengan perilaku mode mock.
  static const reviewsCategoryId = 'reviews';
  static const _reviewsCategory = Kategori(
    id: reviewsCategoryId,
    title: 'Ulasan',
    emoji: '🌟',
    tampilDiBeranda: false,
  );

  final ApiClient _client;
  final MediaUrlResolver _resolveMediaUrl;

  const CategoryRepositoryApi(this._client, this._resolveMediaUrl);

  @override
  Future<List<Kategori>> getCategories({bool homeOnly = false}) async {
    final rows = ApiResponse.list(await _client.get(ApiEndpoints.categories));
    final categories = rows.map(CatalogModel.kategori).toList();
    return List.unmodifiable(homeOnly ? categories : [...categories, _reviewsCategory]);
  }

  @override
  Future<List<Place>> getPlacesByCategory(String categoryId) async {
    if (categoryId == reviewsCategoryId) {
      final places = await _places(ApiEndpoints.places);
      return List.unmodifiable(
        List<Place>.from(places)..sort((a, b) => b.initialRating.compareTo(a.initialRating)),
      );
    }
    return List.unmodifiable(await _places(ApiEndpoints.placesByCategory(categoryId)));
  }

  @override
  Future<List<Place>> getTourPlaces() async {
    final places = await _places(ApiEndpoints.places);
    return List.unmodifiable(
      places.where((place) => place.latitude != null && place.longitude != null),
    );
  }

  @override
  Future<Place?> getPlaceById(String placeId) async {
    try {
      final data = ApiResponse.object(await _client.get(ApiEndpoints.place(placeId)));
      final photos = [
        for (final photo in (data['foto'] as List? ?? const []))
          if (photo is Map) photo.cast<String, dynamic>(),
      ];
      return CatalogModel.place(data, _resolveMediaUrl, photos: photos);
    } on NotFoundException {
      return null;
    }
  }

  @override
  Future<List<Review>> getReviews(String placeId) async {
    final data = ApiResponse.object(await _client.get(ApiEndpoints.placeReviews(placeId)));
    return List.unmodifiable([
      for (final item in (data['items'] as List? ?? const []))
        if (item is Map) CatalogModel.review(item.cast<String, dynamic>(), _resolveMediaUrl),
    ]);
  }

  /// Nama pengulas diambil server dari akun yang login (bukan dari [review]).
  /// Dengan foto: satu request multipart (atomik di server).
  @override
  Future<void> addReview(String placeId, Review review, {List<FotoLampiran> photos = const []}) async {
    final tempatId = int.tryParse(placeId);
    if (tempatId == null) throw ArgumentError('Tempat tidak valid.');
    final rating = review.rating.round().clamp(1, 5);
    if (photos.isEmpty) {
      ApiResponse.ensureSuccess(
        await _client.post(
          ApiEndpoints.reviews,
          body: {'tempat_id': tempatId, 'rating': rating, 'komentar': review.comment},
        ),
      );
      return;
    }
    ApiResponse.ensureSuccess(
      await _client.postMultipart(
        ApiEndpoints.reviews,
        fields: {'tempat_id': '$tempatId', 'rating': '$rating', 'komentar': review.comment},
        files: [
          for (final photo in photos)
            http.MultipartFile.fromBytes(
              'foto',
              photo.bytes,
              // Server memverifikasi format dari isi file (magic bytes).
              filename: photo.name,
            ),
        ],
      ),
    );
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    ApiResponse.ensureSuccess(await _client.delete(ApiEndpoints.review(reviewId)));
  }

  Future<List<Place>> _places(String path) async {
    final rows = ApiResponse.list(await _client.get(path));
    return [for (final row in rows) CatalogModel.place(row, _resolveMediaUrl)];
  }
}
