import '../entities/geo_point.dart';
import '../entities/rekomendasi_terdekat.dart';
import '../repositories/rekomendasi_repository.dart';

class AmbilRekomendasiTerdekat {
  static const radiusPilihan = [500, 1000, 1500, 3000];

  final RekomendasiRepository repository;

  const AmbilRekomendasiTerdekat({required this.repository});

  Future<RekomendasiTerdekat> execute({
    required GeoPoint lokasi,
    int radiusMeter = 1500,
    String? preferensi,
  }) {
    if (lokasi.latitude.abs() > 90 || lokasi.longitude.abs() > 180) {
      throw ArgumentError('Lokasi tidak valid.');
    }
    if (radiusMeter < 100 || radiusMeter > 20000) {
      throw ArgumentError('Radius harus 100 m sampai 20 km.');
    }
    final pref = preferensi?.trim();
    return repository.terdekat(
      lokasi: lokasi,
      radiusMeter: radiusMeter,
      preferensi: pref == null || pref.isEmpty ? null : pref,
    );
  }
}
