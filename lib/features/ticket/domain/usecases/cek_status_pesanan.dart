import '../entities/purchase_info.dart';
import '../repositories/ticket_repository.dart';

/// Status pembayaran yang sudah diverifikasi backend (webhook / cek ke payment gateway).
/// Kembali dari halaman payment gateway TIDAK dianggap bukti pembayaran.
class CekStatusPesanan {
  final TicketRepository repository;

  const CekStatusPesanan({required this.repository});

  Future<OrderStatusResult> execute(String orderCode) async {
    final code = orderCode.trim();
    if (code.isEmpty) throw ArgumentError('Pesanan tidak valid.');
    return repository.checkOrderStatus(code);
  }
}
