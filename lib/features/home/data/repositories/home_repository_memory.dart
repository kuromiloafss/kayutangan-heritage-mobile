import '../../../category/domain/entities/kategori.dart';
import '../../../category/domain/repositories/category_repository.dart';
import '../../domain/repositories/home_repository.dart';

/// Beranda memakai ulang sumber data kategori (mock maupun API).
class HomeRepositoryMemory implements HomeRepository {
  final CategoryRepository _categoryRepository;

  const HomeRepositoryMemory({required this._categoryRepository});

  @override
  Future<List<Kategori>> getHomeCategories() =>
      _categoryRepository.getCategories(homeOnly: true);
}
