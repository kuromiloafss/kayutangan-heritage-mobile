import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Status akses lokasi perangkat.
enum LocationAccess { granted, serviceDisabled, denied, deniedForever }

/// Koordinat sederhana yang tidak bergantung pada package peta mana pun.
typedef Coordinates = ({double latitude, double longitude});

/// Service GPS: izin, status layanan lokasi, ambil posisi sekali, dan
/// stream posisi (hanya dipakai selama halaman peta terlihat).
abstract class LocationService {
  /// Memeriksa layanan GPS & izin. Meminta izin bila belum pernah ditolak
  /// permanen.
  Future<LocationAccess> ensureAccess();

  /// Mengambil posisi satu kali (tidak terus-menerus).
  Future<Coordinates> getCurrentPosition();

  /// Stream posisi. Pemanggil WAJIB membatalkan subscription saat tidak
  /// diperlukan agar baterai tidak terkuras.
  Stream<Coordinates> watchPosition();

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  static const _timeLimit = Duration(seconds: 15);

  const GeolocatorLocationService();

  @override
  Future<LocationAccess> ensureAccess() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return LocationAccess.serviceDisabled;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationAccess.granted;
      case LocationPermission.deniedForever:
        return LocationAccess.deniedForever;
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return LocationAccess.denied;
    }
  }

  @override
  Future<Coordinates> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: _timeLimit,
      ),
    );
    return (latitude: position.latitude, longitude: position.longitude);
  }

  @override
  Stream<Coordinates> watchPosition() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        // Update hanya bila berpindah >= 10 m untuk menghemat baterai.
        distanceFilter: 10,
      ),
    ).map(
      (position) =>
          (latitude: position.latitude, longitude: position.longitude),
    );
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
