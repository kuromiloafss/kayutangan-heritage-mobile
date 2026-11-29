import '../entities/order.dart';
import '../repositories/ticket_repository.dart';

class BatalkanPesanan {
  final TicketRepository repository;

  const BatalkanPesanan({required this.repository});

  Future<Order> execute(Order order) async {
    if (!order.canPay) throw StateError('Pesanan tidak dapat dibatalkan.');
    return repository.cancelOrder(order.code);
  }
}
