import '../entities/geo_point.dart';
import '../entities/rute_jalan.dart';
import '../repositories/routing_repository.dart';

/// Mencari rute melalui jalan untuk 2..25 titik berurutan.
class CariRuteJalan {
  static const maxTitik = 25;

  final RoutingRepository repository;

  const CariRuteJalan({required this.repository});

  Future<RuteJalan> execute({
    required List<GeoPoint> titik,
    ModeRute mode = ModeRute.jalan,
  }) {
    if (titik.length < 2) {
      throw ArgumentError('Rute membutuhkan minimal titik asal dan tujuan.');
    }
    if (titik.length > maxTitik) {
      throw ArgumentError('Rute maksimal $maxTitik titik.');
    }
    return repository.cariRute(titik: titik, mode: mode);
  }
}
