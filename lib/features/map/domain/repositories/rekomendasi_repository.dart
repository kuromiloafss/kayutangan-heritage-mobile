import '../entities/geo_point.dart';
import '../entities/rekomendasi_terdekat.dart';

abstract class RekomendasiRepository {
  /// Koordinat hanya dikirim untuk request ini (tidak disimpan server).
  Future<RekomendasiTerdekat> terdekat({
    required GeoPoint lokasi,
    int? radiusMeter,
    String? preferensi,
  });
}
