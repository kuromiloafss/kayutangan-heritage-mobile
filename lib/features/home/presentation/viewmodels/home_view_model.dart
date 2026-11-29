import '../../../../core/presentation/base_view_model.dart';
import '../../../category/domain/entities/kategori.dart';
import '../../../category/domain/usecases/ambil_kategori.dart';
import '../../domain/usecases/ambil_kategori_beranda.dart';

/// State beranda: kategori unggulan (grid) dan semua kategori (dialog).
class HomeViewModel extends BaseViewModel {
  final AmbilKategoriBeranda _ambilKategoriBeranda;
  final AmbilKategori _ambilSemuaKategori;

  List<Kategori> _kategori = const [];
  List<Kategori> _semuaKategori = const [];
  bool _loaded = false;

  HomeViewModel({
    required this._ambilKategoriBeranda,
    required this._ambilSemuaKategori,
  });

  List<Kategori> get kategori => _kategori;
  List<Kategori> get semuaKategori => _semuaKategori;

  /// Memuat data sekali; panggil dengan [force] untuk refresh / retry.
  Future<void> ambilDataKategori({bool force = false}) async {
    if (_loaded && !force) return;
    final result = await runGuarded(() async {
      final home = await _ambilKategoriBeranda.execute();
      final all = await _ambilSemuaKategori.execute();
      return (home: home, all: all);
    });
    if (result != null) {
      _kategori = result.home;
      _semuaKategori = result.all;
      _loaded = true;
    }
    notifyListeners();
  }
}
