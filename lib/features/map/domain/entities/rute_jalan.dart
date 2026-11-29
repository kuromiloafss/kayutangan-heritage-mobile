import 'geo_point.dart';

/// Moda perjalanan untuk routing.
enum ModeRute {
  jalan('jalan'),
  kendaraan('kendaraan');

  final String apiValue;
  const ModeRute(this.apiValue);
}

/// Rute yang mengikuti jaringan jalan (hasil Routing API melalui backend).
class RuteJalan {
  final ModeRute mode;

  /// Geometri lengkap sepanjang jalan (bukan hanya titik awal & akhir).
  final List<GeoPoint> geometry;
  final int distanceMeters;
  final int durationSeconds;

  const RuteJalan({
    required this.mode,
    required this.geometry,
    required this.distanceMeters,
    required this.durationSeconds,
  });
}
