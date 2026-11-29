import '../../../../core/error/error_mapper.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../category/data/models/catalog_model.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/pencarian.dart';
import '../../domain/repositories/pencarian_repository.dart';

/// `GET /tempat?q=` (tempat resmi, nama & kategori) + `GET /lokasi/cari?q=`
/// (lokasi umum). Kegagalan pencarian umum tidak menggagalkan tempat resmi.
class PencarianRepositoryApi implements PencarianRepository {
  final ApiClient _client;
  final MediaUrlResolver _resolveMediaUrl;

  const PencarianRepositoryApi(this._client, this._resolveMediaUrl);

  @override
  Future<HasilPencarian> cari(String query) async {
    final eksternal = _eksternal(query);
    final rows = ApiResponse.list(await _client.get(ApiEndpoints.places, query: {'q': query}));
    final tempat = [for (final row in rows) CatalogModel.place(row, _resolveMediaUrl)];
    final lain = await eksternal;
    return HasilPencarian(
      query: query,
      tempat: tempat,
      lokasiLain: lain.items,
      eksternalTersedia: lain.tersedia,
      eksternalError: lain.error,
    );
  }

  Future<({List<LokasiEksternal> items, bool tersedia, String? error})> _eksternal(String query) async {
    try {
      final data = ApiResponse.object(await _client.get(ApiEndpoints.searchLocation, query: {'q': query}));
      return (
        tersedia: data['tersedia'] == true,
        error: null,
        items: [
          for (final item in (data['items'] as List? ?? const []))
            if (item is Map && Json.decimal(item['latitude']) != null && Json.decimal(item['longitude']) != null)
              LokasiEksternal(
                nama: Json.string(item['nama'], 'Lokasi'),
                alamat: Json.stringOrNull(item['alamat']),
                point: GeoPoint(
                  latitude: Json.decimal(item['latitude'])!,
                  longitude: Json.decimal(item['longitude'])!,
                ),
              ),
        ],
      );
    } catch (error) {
      return (items: const <LokasiEksternal>[], tersedia: true, error: ErrorMapper.toMessage(error));
    }
  }
}
