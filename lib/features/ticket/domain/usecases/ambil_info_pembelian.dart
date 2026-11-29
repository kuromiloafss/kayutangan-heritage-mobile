import '../entities/purchase_info.dart';
import '../repositories/ticket_repository.dart';

/// Harga & jam pembelian dari server (bukan jam perangkat).
class AmbilInfoPembelian {
  final TicketRepository repository;

  const AmbilInfoPembelian({required this.repository});

  Future<PurchaseInfo> execute({bool force = false}) => repository.getPurchaseInfo(force: force);
}
