import '../../../../core/services/location_service.dart';

export '../../../../core/services/location_service.dart'
    show Coordinates, LocationAccess;

/// Hasil pengambilan lokasi untuk ditandai pada foto.
class LokasiFoto {
  final LocationAccess access;
  final Coordinates? coordinates;

  const LokasiFoto({required this.access, this.coordinates});
}

/// Mengambil koordinat SEKALI (bukan pelacakan terus-menerus) untuk
/// menandai lokasi foto dokumentasi.
class AmbilLokasiFoto {
  final LocationService locationService;

  const AmbilLokasiFoto({required this.locationService});

  Future<LokasiFoto> execute() async {
    final access = await locationService.ensureAccess();
    if (access != LocationAccess.granted) return LokasiFoto(access: access);
    return LokasiFoto(
      access: access,
      coordinates: await locationService.getCurrentPosition(),
    );
  }

  Future<bool> bukaPengaturanLokasi() => locationService.openLocationSettings();
}
