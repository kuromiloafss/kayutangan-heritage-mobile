import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/map_access.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/purchase_info.dart';
import '../../domain/entities/ticket.dart';

/// Pemetaan JSON backend (pesanan, pembayaran payment gateway, tiket, info pembelian)
/// ke entitas domain.
class TicketModel {
  const TicketModel._();

  static OrderStatus orderStatus(Object? value) => switch (value) {
    'MENUNGGU_PEMBAYARAN' => OrderStatus.awaitingPayment,
    'DIBAYAR' => OrderStatus.paid,
    'GAGAL' => OrderStatus.failed,
    'DIBATALKAN' => OrderStatus.cancelled,
    'KEDALUWARSA' => OrderStatus.expired,
    'MENUNGGU_VERIFIKASI_LAMA' => OrderStatus.legacyAwaitingVerification,
    _ => throw const ParsingException(debugMessage: 'Unknown order status'),
  };

  static PaymentState paymentState(Object? value) => switch (value) {
    'SUCCESS' => PaymentState.success,
    'FAILED' => PaymentState.failed,
    'EXPIRED' => PaymentState.expired,
    'CANCELLED' => PaymentState.cancelled,
    _ => PaymentState.pending,
  };

  static TicketUsage usage(Object? value) => switch (value) {
    'CHECKED_IN' => TicketUsage.checkedIn,
    'EXPIRED' => TicketUsage.expired,
    'CANCELLED' => TicketUsage.cancelled,
    _ => TicketUsage.active,
  };

  static DateTime _calendar(Object? value, String field) {
    final date = Json.calendarDate(value);
    if (date == null) throw ParsingException(debugMessage: 'Invalid $field');
    return date;
  }

  static String _hhmm(Object? value) {
    final text = Json.string(value);
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  static String _required(Map<String, dynamic> json, String field) {
    final value = Json.stringOrNull(json[field]);
    if (value == null) throw ParsingException(debugMessage: 'Missing $field');
    return value;
  }

  static PaymentInstruction? _instruction(Object? value) {
    if (value is! Map) return null;
    final json = value.cast<String, dynamic>();
    final type = switch (json['jenis']) {
      'QRIS' => PaymentInstructionType.qris,
      'VA' => PaymentInstructionType.virtualAccount,
      'BILL' => PaymentInstructionType.bill,
      _ => null,
    };
    if (type == null) return null;
    final qr = Json.stringOrNull(json['qr_string']);
    final number = Json.stringOrNull(json['nomor']);
    // Instruksi tanpa isi yang bisa dibayar diabaikan.
    if (type == PaymentInstructionType.qris ? qr == null : number == null) return null;
    return PaymentInstruction(
      type: type,
      qrString: qr,
      qrImageUrl: _https(json['qr_image_url']),
      bank: Json.stringOrNull(json['bank']),
      number: number,
      billerCode: Json.stringOrNull(json['biller_code']),
      simulatorUrl: _https(json['simulator_url']),
    );
  }

  /// Hanya URL https yang dipakai (tautan dari server).
  static String? _https(Object? value) {
    final text = Json.stringOrNull(value);
    return text != null && text.startsWith('https://') ? text : null;
  }

  static PaymentInfo? _payment(Object? value) {
    if (value is! Map) return null;
    final json = value.cast<String, dynamic>();
    return PaymentInfo(
      invoiceNumber: Json.string(json['invoice_number']),
      method: Json.string(json['metode']),
      methodLabel: Json.string(json['metode_label'], Json.string(json['metode'])),
      state: paymentState(json['status']),
      paymentUrl: Json.stringOrNull(json['payment_url']),
      instruction: _instruction(json['instruksi']),
      amount: json['jumlah'] == null ? null : Json.integer(json['jumlah']),
      expiresAt: Json.date(json['kedaluwarsa_pada']),
      paidAt: Json.date(json['dibayar_pada']),
    );
  }

  /// Jam kunjungan dari server: {hari, jenis, buka, tutup}.
  static VisitHours? visitHours(Object? value) {
    if (value is! Map) return null;
    final open = Json.stringOrNull(value['buka']);
    final close = Json.stringOrNull(value['tutup']);
    if (open == null || close == null) return null;
    return VisitHours(day: Json.stringOrNull(value['hari']), open: open, close: close, weekend: value['jenis'] == 'weekend');
  }

  static VisitSchedule _visitSchedule(Map<String, dynamic> json) {
    final raw = json['jadwal_kunjungan'] is Map
        ? (json['jadwal_kunjungan'] as Map).cast<String, dynamic>()
        : ((json['jadwal_pembelian'] as Map?)?['jadwal'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    VisitHours hours(Object? v, bool weekend, String open, String close) => VisitHours(
      open: v is Map ? Json.string(v['buka'], open) : open,
      close: v is Map ? Json.string(v['tutup'], close) : close,
      weekend: weekend,
    );
    // Nilai cadangan hanya bila server lama belum mengirim jadwal; validasi tetap di server.
    return VisitSchedule(
      weekday: hours(raw['senin_jumat'], false, '07:00', '19:30'),
      weekend: hours(raw['sabtu_minggu'], true, '07:00', '22:00'),
    );
  }

  static Order order(Map<String, dynamic> json) => Order(
    code: _required(json, 'kode_pesanan'),
    visitorName: Json.string(json['nama_pemesan']),
    visitDate: _calendar(json['tanggal_kunjungan'], 'tanggal_kunjungan'),
    visitTime: _hhmm(json['waktu_kunjungan']),
    visitHours: visitHours(json['jam_kunjungan']),
    category: Json.string(json['kategori_pengunjung']),
    ticketCount: Json.integer(json['jumlah_tiket'], 1),
    pricePerTicket: Json.integer(json['harga_satuan']),
    subtotal: Json.integer(json['subtotal']),
    serviceFee: Json.integer(json['biaya_tambahan']),
    totalPrice: Json.integer(json['total']),
    status: orderStatus(json['status']),
    statusMessage: Json.string(json['pesan_status']),
    paymentDeadline: Json.date(json['batas_bayar']),
    paidAt: Json.date(json['dibayar_pada']),
    createdAt: Json.date(json['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    ticketCode: Json.stringOrNull(json['kode_tiket']),
    payment: _payment(json['pembayaran']),
    isLegacy: json['sumber'] == 'lama',
  );

  static Ticket ticket(Map<String, dynamic> json) => Ticket(
    ticketCode: _required(json, 'kode_tiket'),
    orderCode: Json.stringOrNull(json['kode_pesanan']),
    visitorName: Json.string(json['nama_pengunjung']),
    visitDate: _calendar(json['tanggal_kunjungan'], 'tanggal_kunjungan'),
    visitTime: _hhmm(json['waktu_kunjungan']),
    visitHours: visitHours(json['jam_kunjungan']),
    category: Json.string(json['kategori_pengunjung']),
    ticketCount: Json.integer(json['jumlah_tiket'], 1),
    pricePerTicket: Json.integer(json['harga_satuan']),
    totalPrice: Json.integer(json['total_harga']),
    usage: usage(json['status_penggunaan']),
    // QR hanya bila server menyatakan tiket masih boleh ditampilkan.
    qrData: json['qr_tersedia'] == true ? Json.stringOrNull(json['qr']) : null,
    validToday: json['berlaku_hari_ini'] == true,
    firstCheckIn: Json.date(json['check_in_pertama']),
    paymentMethod: Json.stringOrNull(json['metode_pembayaran']),
    paidAt: Json.date(json['dibayar_pada']),
  );

  static MapAccess mapAccess(Map<String, dynamic> json) {
    final next = json['tiket_berikutnya'];
    return MapAccess(
      granted: json['akses'] == true,
      ticketCode: Json.stringOrNull(json['kode_tiket']),
      nextTicketDate: next is Map ? Json.calendarDate(next['tanggal_kunjungan']) : null,
    );
  }

  static PurchaseInfo purchaseInfo(Map<String, dynamic> json) {
    final harga = json['harga'];
    final jadwal = json['jadwal_pembelian'];
    if (jadwal is! Map) throw const ParsingException(debugMessage: 'Missing jadwal_pembelian');
    final j = jadwal.cast<String, dynamic>();
    final methods = json['metode_pembayaran'];
    return PurchaseInfo(
      prices: {
        if (harga is Map)
          for (final entry in harga.entries) '${entry.key}': Json.integer(entry.value),
      },
      serviceFee: Json.integer(json['biaya_tambahan']),
      paymentTimeoutMinutes: Json.integer(json['batas_bayar_menit'], 10),
      maxTicketsPerOrder: Json.integer(json['maks_tiket_per_pesanan'], 10),
      maxDaysAhead: Json.integer(json['maks_hari_pemesanan'], 90),
      paymentAvailable: json['pembayaran_tersedia'] == true,
      providerName: Json.stringOrNull(json['penyedia_pembayaran']) ?? 'payment gateway',
      paymentMethods: [
        if (methods is List)
          for (final m in methods)
            if (m is Map)
              PaymentMethod(
                code: Json.string(m['kode']),
                name: Json.string(m['nama']),
                group: Json.string(m['grup']),
              ),
      ],
      schedule: PurchaseSchedule(
        isOpen: j['buka'] == true,
        today: _calendar(j['tanggal_hari_ini'], 'tanggal_hari_ini'),
        defaultVisitDate: _calendar(j['tanggal_default'], 'tanggal_default'),
        openTime: Json.string(j['jam_buka']),
        closeTime: Json.string(j['jam_tutup']),
        message: Json.string(j['pesan']),
        serverTime: Json.date(j['waktu_server']) ?? DateTime.now(),
        reopensAt: Json.date(j['dibuka_lagi_pada']),
        visitSchedule: _visitSchedule(json),
        todayVisitEnded: j['kunjungan_hari_ini_berakhir'] == true,
      ),
    );
  }
}
