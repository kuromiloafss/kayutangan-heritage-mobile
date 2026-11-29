import 'purchase_info.dart';

/// Status penggunaan tiket (terpisah dari status pembayaran):
/// `ACTIVE` → [active], `CHECKED_IN` → [checkedIn], `EXPIRED` → [expired],
/// `CANCELLED` → [cancelled].
enum TicketUsage { active, checkedIn, expired, cancelled }

/// Tiket yang sudah terbit (pembayaran terverifikasi backend).
class Ticket {
  static const defaultLocation = 'Kayutangan Heritage';
  static const defaultSubLocation = 'Malang';

  final String ticketCode;

  /// Nomor transaksi (null untuk tiket sistem lama).
  final String? orderCode;
  final String visitorName;
  final DateTime visitDate;

  /// Format `HH:mm`.
  final String visitTime;

  /// Jam kunjungan pada tanggal kunjungan (dari server).
  final VisitHours? visitHours;
  final String category;
  final int ticketCount;
  final int pricePerTicket;
  final int totalPrice;
  final String location;
  final String subLocation;
  final TicketUsage usage;

  /// Isi QR dari server. Null bila tiket sudah tidak berlaku (QR lama tidak
  /// boleh ditampilkan lagi).
  final String? qrData;

  /// Tiket berlaku pada hari ini (menurut tanggal server WIB).
  final bool validToday;
  final DateTime? firstCheckIn;
  final String? paymentMethod;
  final DateTime? paidAt;

  const Ticket({
    required this.ticketCode,
    required this.visitorName,
    required this.visitDate,
    required this.visitTime,
    this.visitHours,
    required this.category,
    required this.ticketCount,
    required this.pricePerTicket,
    required this.totalPrice,
    this.orderCode,
    this.location = defaultLocation,
    this.subLocation = defaultSubLocation,
    this.usage = TicketUsage.active,
    this.qrData,
    this.validToday = false,
    this.firstCheckIn,
    this.paymentMethod,
    this.paidAt,
  });

  /// QR hanya ditampilkan bila server memberikannya.
  bool get canShowQr => qrData != null && qrData!.isNotEmpty;

  /// Masih bisa dipakai masuk (aktif, atau sudah check-in dan hari ini = re-entry).
  bool get isUsable => canShowQr;
}
