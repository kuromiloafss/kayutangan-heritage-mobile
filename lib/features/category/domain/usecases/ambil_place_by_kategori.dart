import '../entities/place.dart';
import '../repositories/category_repository.dart';

class AmbilPlaceByKategori {
  final CategoryRepository repository;

  const AmbilPlaceByKategori({required this.repository});

  Future<List<Place>> execute({required String categoryId}) async {
    if (categoryId.trim().isEmpty) {
      throw ArgumentError('Kategori tidak valid');
    }
    return repository.getPlacesByCategory(categoryId);
  }
}
