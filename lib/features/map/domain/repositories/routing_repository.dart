import '../entities/geo_point.dart';
import '../entities/rute_jalan.dart';

/// Routing mengikuti jalan (provider & API key berada di backend).
abstract class RoutingRepository {
  /// [titik] berurutan: asal → (persinggahan) → tujuan.
  Future<RuteJalan> cariRute({
    required List<GeoPoint> titik,
    required ModeRute mode,
  });
}
