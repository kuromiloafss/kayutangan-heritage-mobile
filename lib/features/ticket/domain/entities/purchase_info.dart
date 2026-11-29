import 'order.dart';
import 'ticket.dart';

/// Metode pembayaran payment gateway yang aktif di server.
class PaymentMethod {
  final String code;
  final String name;
  final String group;

  const PaymentMethod({required this.code, required this.name, required this.group});
}

/// Jam pembelian dari server (WIB). Aplikasi tidak memakai jam perangkat
/// untuk memutuskan boleh/tidaknya membeli.
class PurchaseSchedule {
  final bool isOpen;

  /// Tanggal hari ini menurut server (WIB).
  final DateTime today;

  /// Tanggal kunjungan default dari server.
  final DateTime defaultVisitDate;
  final String openTime;
  final String closeTime;
  final String message;
  final DateTime serverTime;
  final DateTime? reopensAt;

  const PurchaseSchedule({
    required this.isOpen,
    required this.today,
    required this.defaultVisitDate,
    required this.openTime,
    required this.closeTime,
    required this.message,
    required this.serverTime,
    this.reopensAt,
  });
}

/// Info halaman pembelian: harga, jadwal, batas, metode pembayaran.
class PurchaseInfo {
  final Map<String, int> prices;
  final int serviceFee;
  final int paymentTimeoutMinutes;
  final int maxTicketsPerOrder;
  final int maxDaysAhead;
  final PurchaseSchedule schedule;
  final bool paymentAvailable;
  final List<PaymentMethod> paymentMethods;

  /// Nama payment gateway aktif di server (mis. Midtrans).
  final String providerName;

  const PurchaseInfo({
    required this.prices,
    required this.serviceFee,
    required this.paymentTimeoutMinutes,
    required this.maxTicketsPerOrder,
    required this.maxDaysAhead,
    required this.schedule,
    required this.paymentAvailable,
    required this.paymentMethods,
    this.providerName = 'payment gateway',
  });
}

/// Hasil cek status pesanan: pesanan + tiket (bila sudah terbit).
class OrderStatusResult {
  final Order order;
  final Ticket? ticket;

  const OrderStatusResult({required this.order, this.ticket});
}
