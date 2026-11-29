import '../../../../core/services/location_service.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/repositories/user_location_repository.dart';

/// Adapter dari [LocationService] (core) ke entitas domain peta.
class UserLocationRepositoryDevice implements UserLocationRepository {
  final LocationService _locationService;

  const UserLocationRepositoryDevice({required this._locationService});

  @override
  Future<LocationAccess> checkAccess() => _locationService.ensureAccess();

  @override
  Future<GeoPoint> getCurrentPosition() async {
    final position = await _locationService.getCurrentPosition();
    return GeoPoint(latitude: position.latitude, longitude: position.longitude);
  }

  @override
  Stream<GeoPoint> watchPosition() => _locationService.watchPosition().map(
    (position) =>
        GeoPoint(latitude: position.latitude, longitude: position.longitude),
  );

  @override
  Future<void> openAppSettings() => _locationService.openAppSettings();

  @override
  Future<void> openLocationSettings() =>
      _locationService.openLocationSettings();
}
