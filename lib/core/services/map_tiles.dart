/// Konfigurasi peta OpenStreetMap (gratis, tanpa API key) untuk flutter_map.
///
/// Kebijakan tile OSM (https://operations.osmfoundation.org/policies/tiles/)
/// mewajibkan user-agent aplikasi yang jelas dan atribusi yang terlihat.
/// Untuk trafik besar, ganti [tileUrl] dengan penyedia tile lain/self-hosted.
class MapTiles {
  const MapTiles._();

  /// Dapat diganti lewat `--dart-define=MAP_TILE_URL=...` (mis. Geoapify /
  /// server tile sendiri) tanpa mengubah kode.
  static const tileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );
  static const userAgentPackage = 'com.kayutangan.heritage';
  static const attribution = '© OpenStreetMap contributors';
}
