import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/place.dart';
import '../../domain/usecases/ambil_place_by_kategori.dart';

/// State daftar tempat dalam satu kategori. Dibuat per halaman (bukan
/// singleton) agar data kategori sebelumnya tidak sempat tampil.
class CategoryViewModel extends BaseViewModel {
  final AmbilPlaceByKategori _ambilPlaceByKategori;

  List<Place> _places = const [];
  String? _categoryId;

  CategoryViewModel({required this._ambilPlaceByKategori});

  List<Place> get places => _places;

  Future<void> ambilPlaceByKategoriData(String categoryId) async {
    _categoryId = categoryId;
    final result = await runGuarded(
      () => _ambilPlaceByKategori.execute(categoryId: categoryId),
    );
    if (result != null) _places = result;
    notifyListeners();
  }

  Future<void> retry() async {
    final id = _categoryId;
    if (id != null) await ambilPlaceByKategoriData(id);
  }
}
