import '../repositories/user_location_repository.dart';

/// Memastikan GPS aktif & izin lokasi diberikan.
class PeriksaAksesLokasi {
  final UserLocationRepository repository;

  const PeriksaAksesLokasi({required this.repository});

  Future<LocationAccess> execute() => repository.checkAccess();
}
