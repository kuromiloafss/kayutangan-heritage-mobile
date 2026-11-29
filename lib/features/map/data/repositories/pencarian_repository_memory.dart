import '../../../category/domain/repositories/category_repository.dart';
import '../../domain/entities/pencarian.dart';
import '../../domain/repositories/pencarian_repository.dart';

/// Mode mock: mencari di katalog lokal (nama & kategori), tanpa lokasi umum.
class PencarianRepositoryMemory implements PencarianRepository {
  final CategoryRepository _categoryRepository;

  const PencarianRepositoryMemory(this._categoryRepository);

  @override
  Future<HasilPencarian> cari(String query) async {
    final q = query.toLowerCase();
    final places = await _categoryRepository.getTourPlaces();
    final hasil = places
        .where((p) => p.title.toLowerCase().contains(q) || p.categoryName.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        final aStarts = a.title.toLowerCase().startsWith(q) ? 0 : 1;
        final bStarts = b.title.toLowerCase().startsWith(q) ? 0 : 1;
        return aStarts - bStarts;
      });
    return HasilPencarian(query: query, tempat: List.unmodifiable(hasil));
  }
}
