import '../entities/order.dart';
import '../repositories/ticket_repository.dart';

/// Riwayat transaksi; tidak pernah dihapus walau tiketnya kedaluwarsa.
class AmbilRiwayatTransaksi {
  final TicketRepository repository;

  const AmbilRiwayatTransaksi({required this.repository});

  Future<List<Order>> execute() => repository.getMyOrders();
}
