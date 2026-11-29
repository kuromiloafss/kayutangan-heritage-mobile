import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/rute_jalan.dart';
import '../../domain/repositories/routing_repository.dart';

/// `GET /routing?mode=jalan|kendaraan&titik=lat,lng;lat,lng` — backend
/// meneruskan ke Routing API (OSRM/Geoapify) dan mengembalikan geometri jalan.
class RoutingRepositoryApi implements RoutingRepository {
  final ApiClient _client;

  const RoutingRepositoryApi(this._client);

  @override
  Future<RuteJalan> cariRute({
    required List<GeoPoint> titik,
    required ModeRute mode,
  }) async {
    final Map<String, dynamic> data;
    try {
      data = ApiResponse.object(
        await _client.get(
          ApiEndpoints.routing,
          query: {
            'mode': mode.apiValue,
            'titik': titik
                .map((p) => '${p.latitude.toStringAsFixed(6)},${p.longitude.toStringAsFixed(6)}')
                .join(';'),
          },
        ),
      );
    } on ServerException {
      throw const FeatureUnavailableException(
        userMessage: 'Layanan rute sedang tidak tersedia. Coba lagi nanti.',
      );
    }
    final geometry = <GeoPoint>[
      for (final point in (data['geometri'] as List? ?? const []))
        if (point is List && point.length >= 2)
          if ((Json.decimal(point[0]), Json.decimal(point[1])) case (final lat?, final lng?))
            GeoPoint(latitude: lat, longitude: lng),
    ];
    if (geometry.length < 2) {
      throw const ParsingException(debugMessage: 'Routing geometry missing');
    }
    return RuteJalan(
      mode: mode,
      geometry: geometry,
      distanceMeters: Json.integer(data['jarak_meter']),
      durationSeconds: Json.integer(data['durasi_detik']),
    );
  }
}

/// Mode mock (tanpa backend): routing jalan tidak tersedia. Sengaja TIDAK
/// membuat garis lurus sebagai pengganti.
class RoutingRepositoryUnavailable implements RoutingRepository {
  const RoutingRepositoryUnavailable();

  @override
  Future<RuteJalan> cariRute({
    required List<GeoPoint> titik,
    required ModeRute mode,
  }) async {
    throw const FeatureUnavailableException(
      userMessage: 'Rute mengikuti jalan membutuhkan koneksi ke server (mode API).',
    );
  }
}
