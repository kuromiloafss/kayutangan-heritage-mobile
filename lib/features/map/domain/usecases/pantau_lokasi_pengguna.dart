import '../entities/geo_point.dart';
import '../repositories/user_location_repository.dart';

/// Posisi pengguna: sekali ambil & pemantauan berkelanjutan selama peta aktif.
class PantauLokasiPengguna {
  final UserLocationRepository repository;

  const PantauLokasiPengguna({required this.repository});

  Future<GeoPoint> posisiSaatIni() => repository.getCurrentPosition();

  Stream<GeoPoint> execute() => repository.watchPosition();
}
