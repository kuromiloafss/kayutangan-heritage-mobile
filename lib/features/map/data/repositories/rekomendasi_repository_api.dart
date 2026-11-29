import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../category/data/models/catalog_model.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/rekomendasi_terdekat.dart';
import '../../domain/repositories/rekomendasi_repository.dart';

/// `POST /ai/rekomendasi-terdekat` — jarak dihitung backend; AI hanya memilih
/// dari tempat yang ada di database dan memberi alasan.
class RekomendasiRepositoryApi implements RekomendasiRepository {
  final ApiClient _client;
  final MediaUrlResolver _resolveMediaUrl;

  const RekomendasiRepositoryApi(this._client, this._resolveMediaUrl);

  @override
  Future<RekomendasiTerdekat> terdekat({required GeoPoint lokasi, int? radiusMeter, String? preferensi}) async {
    final body = <String, Object>{
      'latitude': double.parse(lokasi.latitude.toStringAsFixed(6)),
      'longitude': double.parse(lokasi.longitude.toStringAsFixed(6)),
    };
    if (radiusMeter != null) body['radius'] = radiusMeter;
    if (preferensi != null) body['preferensi'] = preferensi;
    final data = ApiResponse.object(await _client.post(ApiEndpoints.nearbyRecommendation, body: body));
    return RekomendasiTerdekat(
      sumber: Json.string(data['sumber'], 'data'),
      pesan: Json.string(data['pesan']),
      radiusMeter: Json.integer(data['radius_meter'], radiusMeter ?? 0),
      items: [
        for (final item in (data['rekomendasi'] as List? ?? const []))
          if (item is Map && item['tempat'] is Map)
            ItemRekomendasi(
              place: CatalogModel.place((item['tempat'] as Map).cast<String, dynamic>(), _resolveMediaUrl),
              jarakMeter: Json.integer(item['jarak_meter']),
              jarakTeks: Json.string(item['jarak_teks']),
              alasan: Json.string(item['alasan']),
              alasanDariAi: item['alasan_sumber'] == 'ai',
            ),
      ],
    );
  }
}

/// Mode mock: rekomendasi AI butuh Backend Utama.
class RekomendasiRepositoryUnavailable implements RekomendasiRepository {
  const RekomendasiRepositoryUnavailable();

  @override
  Future<RekomendasiTerdekat> terdekat({required GeoPoint lokasi, int? radiusMeter, String? preferensi}) =>
      throw const FeatureUnavailableException(
        userMessage: 'Rekomendasi AI terdekat membutuhkan koneksi ke server (mode API).',
      );
}
