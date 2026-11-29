import '../entities/map_access.dart';
import '../entities/order.dart';
import '../entities/purchase_info.dart';
import '../entities/ticket.dart';

/// Kontrak data tiket. Server (Backend Utama) adalah sumber kebenaran untuk
/// harga, jam pembelian, status pembayaran, dan status tiket.
abstract class TicketRepository {
  /// Harga, jadwal pembelian (WIB, waktu server), metode pembayaran.
  Future<PurchaseInfo> getPurchaseInfo({bool force = false});

  /// Harga per tiket untuk estimasi di form. Total final dari server.
  Future<int> getPricePerTicket(String category);

  Future<Order> createOrder(OrderRequest request);

  Future<Order> getOrder(String orderCode);

  /// Membuat transaksi payment gateway untuk metode terpilih; pesanan berisi URL bayar.
  Future<Order> startPayment(String orderCode, String methodCode);

  /// Status terverifikasi server (+ tiket bila sudah terbit).
  Future<OrderStatusResult> checkOrderStatus(String orderCode);

  Future<Order> cancelOrder(String orderCode);

  /// Riwayat transaksi (termasuk pesanan sistem lama).
  Future<List<Order>> getMyOrders();

  Future<List<Ticket>> getMyTickets();

  Future<Ticket?> getTicketByCode(String ticketCode);

  /// Hak akses Maps (tiket valid hari ini) menurut backend.
  Future<MapAccess> checkMapAccess();

  /// Membersihkan cache (saat logout).
  Future<void> clear();
}
