import '../../../category/domain/entities/place.dart';

/// Filter titik wisata di peta berdasarkan kategori & kata kunci nama.
class CariTempat {
  static const semuaKategori = 'all';

  const CariTempat();

  List<Place> execute({
    required List<Place> places,
    String categoryKey = semuaKategori,
    String query = '',
  }) {
    final keyword = query.trim().toLowerCase();
    return places
        .where((place) {
          final matchesCategory =
              categoryKey == semuaKategori || place.categoryKey == categoryKey;
          final matchesQuery =
              keyword.isEmpty || place.title.toLowerCase().contains(keyword);
          return matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }
}
