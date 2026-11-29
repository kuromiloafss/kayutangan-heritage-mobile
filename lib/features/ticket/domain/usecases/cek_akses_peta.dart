import '../entities/map_access.dart';
import '../repositories/ticket_repository.dart';

/// Menanyakan ke backend apakah pengguna boleh membuka Maps hari ini.
class CekAksesPeta {
  final TicketRepository repository;

  const CekAksesPeta({required this.repository});

  Future<MapAccess> execute() => repository.checkMapAccess();
}
