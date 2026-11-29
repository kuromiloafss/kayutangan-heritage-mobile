import 'order.dart';
import 'ticket.dart';

/// Metode pembayaran payment gateway yang aktif di server.
class PaymentMethod {
  final String code;
  final String name;
  final String group;

  const PaymentMethod({required this.code, required this.name, required this.group});
}

/// Jam kunjungan satu hari (WIB), format `HH:mm`.
class VisitHours {
  /// Nama hari (Indonesia) bila dikirim server, mis. "Sabtu".
  final String? day;
  final String open;
  final String close;
  final bool weekend;

  const VisitHours({this.day, required this.open, required this.close, required this.weekend});

  int get openMinutes => _menit(open);
  int get closeMinutes => _menit(close);

  /// Waktu `HH:mm` di dalam jam kunjungan (batas akhir inklusif).
  bool contains(int hour, int minute) {
    final m = hour * 60 + minute;
    return m >= openMinutes && m <= closeMinutes;
  }

  static int _menit(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }
}

/// Jadwal kunjungan mingguan dari server: Senin–Jumat & Sabtu–Minggu.
/// Jam kunjungan ditentukan HARI pada tanggal kunjungan (bukan tanggal beli).
class VisitSchedule {
  final VisitHours weekday;
  final VisitHours weekend;

  const VisitSchedule({required this.weekday, required this.weekend});

  static const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

  /// Jam kunjungan untuk tanggal kunjungan tertentu.
  VisitHours forDate(DateTime date) {
    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
    final j = isWeekend ? weekend : weekday;
    return VisitHours(day: _hari[date.weekday - 1], open: j.open, close: j.close, weekend: isWeekend);
  }
}

/// Info waktu pembelian dari server (WIB). Pembelian tersedia 24 jam; yang
/// dibatasi adalah JAM KUNJUNGAN sesuai hari pada tanggal kunjungan. Aplikasi
/// tidak memakai jam perangkat.
class PurchaseSchedule {
  /// Selalu true (pembelian 24 jam); dipertahankan untuk kompatibilitas.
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

  /// Jadwal kunjungan mingguan (dari server).
  final VisitSchedule visitSchedule;

  /// Jam kunjungan HARI INI sudah berakhir (tiket hari ini tidak bisa dibeli).
  final bool todayVisitEnded;

  const PurchaseSchedule({
    required this.isOpen,
    required this.today,
    required this.defaultVisitDate,
    required this.openTime,
    required this.closeTime,
    required this.message,
    required this.serverTime,
    required this.visitSchedule,
    this.todayVisitEnded = false,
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
