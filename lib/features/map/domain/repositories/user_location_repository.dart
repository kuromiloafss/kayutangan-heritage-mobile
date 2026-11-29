import '../../../../core/services/location_service.dart';
import '../entities/geo_point.dart';

export '../../../../core/services/location_service.dart' show LocationAccess;

abstract class UserLocationRepository {
  /// Memastikan GPS aktif & izin lokasi diberikan.
  Future<LocationAccess> checkAccess();

  /// Posisi satu kali.
  Future<GeoPoint> getCurrentPosition();

  /// Posisi berkelanjutan selama halaman peta aktif.
  Stream<GeoPoint> watchPosition();

  Future<void> openAppSettings();

  Future<void> openLocationSettings();
}
