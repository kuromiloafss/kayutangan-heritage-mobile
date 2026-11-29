import '../entities/order.dart';
import '../repositories/ticket_repository.dart';

/// Memulai pembayaran payment gateway untuk metode terpilih.
class MulaiPembayaran {
  final TicketRepository repository;

  const MulaiPembayaran({required this.repository});

  Future<Order> execute({required Order order, required String? methodCode}) async {
    if (order.isPaid) throw StateError('Pesanan sudah dibayar.');
    if (!order.canPay) throw StateError(order.statusMessage.isNotEmpty ? order.statusMessage : 'Pesanan tidak dapat dibayar.');
    final method = methodCode?.trim() ?? '';
    if (method.isEmpty) throw ArgumentError('Pilih metode pembayaran terlebih dahulu.');
    final updated = await repository.startPayment(order.code, method);
    // Gateway mengembalikan halaman bayar (Snap) ATAU instruksi bayar (QRIS / VA).
    if (updated.payment?.paymentUrl == null && updated.payment?.instruction == null) {
      throw StateError('Instruksi pembayaran tidak tersedia. Coba lagi.');
    }
    return updated;
  }
}
