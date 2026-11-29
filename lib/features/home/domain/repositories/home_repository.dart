import '../../../category/domain/entities/kategori.dart';

abstract class HomeRepository {
  Future<List<Kategori>> getHomeCategories();
}
