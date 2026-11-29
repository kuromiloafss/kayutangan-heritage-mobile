import '../repositories/user_location_repository.dart';

/// Membuka pengaturan aplikasi / lokasi saat izin ditolak atau GPS mati.
class BukaPengaturanLokasi {
  final UserLocationRepository repository;

  const BukaPengaturanLokasi({required this.repository});

  Future<void> aplikasi() => repository.openAppSettings();

  Future<void> layananLokasi() => repository.openLocationSettings();
}
