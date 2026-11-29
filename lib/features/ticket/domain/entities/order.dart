import 'purchase_info.dart';

/// Kategori pengunjung yang diterima backend (`kategori_pengunjung`).
class VisitorCategory {
  static const local = 'Lokal';
  static const tourist = 'Turis';
  static const values = [local, tourist];

  const VisitorCategory._();
}

/// Status pesanan dari backend (`status` pesanan). Hanya server yang
/// mengubah status; aplikasi tidak pernah menentukan pembayaran berhasil.
enum OrderStatus {
  awaitingPayment, // MENUNGGU_PEMBAYARAN
  paid, // DIBAYAR
  failed, // GAGAL (boleh coba metode lain sebelum batas waktu)
  cancelled, // DIBATALKAN
  expired, // KEDALUWARSA
  legacyAwaitingVerification, // pesanan sistem lama (QRIS manual)
}

/// Status percobaan pembayaran payment gateway.
enum PaymentState { pending, success, failed, expired, cancelled }

/// Jenis instruksi bayar yang ditampilkan langsung di aplikasi.
enum PaymentInstructionType { qris, virtualAccount, bill }

/// Instruksi pembayaran dari backend (dibuat oleh payment gateway): QR QRIS
/// atau nomor Virtual Account. Bukan bukti lunas — status tetap dari server.
class PaymentInstruction {
  final PaymentInstructionType type;

  /// Isi QR QRIS (dirender sebagai QR di aplikasi).
  final String? qrString;

  /// URL gambar QR dari gateway (dipakai di simulator QRIS sandbox).
  final String? qrImageUrl;

  /// Bank (BCA, BNI, BRI, PERMATA, MANDIRI, ...).
  final String? bank;

  /// Nomor VA / bill key.
  final String? number;

  /// Kode perusahaan (Mandiri Bill).
  final String? billerCode;

  /// Simulator pembayaran resmi gateway — hanya ada di mode sandbox.
  final String? simulatorUrl;

  const PaymentInstruction({
    required this.type,
    this.qrString,
    this.qrImageUrl,
    this.bank,
    this.number,
    this.billerCode,
    this.simulatorUrl,
  });

  bool get isSandbox => simulatorUrl != null;
}

/// Percobaan pembayaran terakhir (atau yang berhasil) untuk sebuah pesanan.
class PaymentInfo {
  final String invoiceNumber;
  final String method;
  final String methodLabel;
  final PaymentState state;

  /// Halaman pembayaran payment gateway; null bila sudah tidak bisa dibayar.
  final String? paymentUrl;

  /// QRIS / nomor VA untuk dibayar langsung; null bila sudah tidak bisa dibayar.
  final PaymentInstruction? instruction;

  /// Nominal yang ditagihkan gateway (sama dengan total pesanan).
  final int? amount;
  final DateTime? expiresAt;
  final DateTime? paidAt;

  const PaymentInfo({
    required this.invoiceNumber,
    required this.method,
    required this.methodLabel,
    required this.state,
    this.paymentUrl,
    this.instruction,
    this.amount,
    this.expiresAt,
    this.paidAt,
  });
}

/// Pesanan (order) = nomor transaksi. Tiket baru terbit setelah pembayaran
/// diverifikasi backend.
class Order {
  /// Kode pesanan / nomor transaksi (`kode_pesanan`).
  final String code;
  final String visitorName;
  final DateTime visitDate;

  /// Format `HH:mm`.
  final String visitTime;

  /// Jam kunjungan pada tanggal kunjungan (dari server).
  final VisitHours? visitHours;
  final String category;
  final int ticketCount;
  final int pricePerTicket;
  final int subtotal;
  final int serviceFee;
  final int totalPrice;
  final OrderStatus status;
  final String statusMessage;
  final DateTime? paymentDeadline;
  final DateTime? paidAt;
  final DateTime createdAt;

  /// Kode tiket bila sudah terbit.
  final String? ticketCode;
  final PaymentInfo? payment;

  /// Pesanan dari sistem lama (sebelum payment gateway) — hanya riwayat.
  final bool isLegacy;

  const Order({
    required this.code,
    required this.visitorName,
    required this.visitDate,
    required this.visitTime,
    this.visitHours,
    required this.category,
    required this.ticketCount,
    required this.pricePerTicket,
    required this.subtotal,
    required this.serviceFee,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.statusMessage = '',
    this.paymentDeadline,
    this.paidAt,
    this.ticketCode,
    this.payment,
    this.isLegacy = false,
  });

  bool get isPaid => status == OrderStatus.paid;

  /// Masih bisa memilih/mengganti metode pembayaran.
  bool get canPay =>
      status == OrderStatus.awaitingPayment || status == OrderStatus.failed;

  bool get isFinalFailure =>
      status == OrderStatus.cancelled || status == OrderStatus.expired;
}

/// Data yang diisi pengunjung di form pembelian tiket. Jumlah tiket selalu 1
/// (1 akun = 1 tiket per tanggal kunjungan, divalidasi backend).
class OrderRequest {
  final String visitorName;
  final DateTime visitDate;
  final String visitTime;
  final String category;

  const OrderRequest({
    required this.visitorName,
    required this.visitDate,
    required this.visitTime,
    required this.category,
  });
}

/// Nilai awal form pembelian tiket (nama diambil dari akun yang login).
class TicketFormDefaults {
  final String visitorName;
  final String category;

  const TicketFormDefaults({
    required this.visitorName,
    this.category = VisitorCategory.local,
  });
}
