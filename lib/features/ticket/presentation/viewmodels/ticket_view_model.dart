import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/utils/phone_classifier.dart';
import '../../../auth/domain/usecases/ambil_pengguna_aktif.dart';
import '../../../auth/domain/usecases/segarkan_pengguna_aktif.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/purchase_info.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/ambil_info_pembelian.dart';
import '../../domain/usecases/ambil_riwayat_transaksi.dart';
import '../../domain/usecases/ambil_tiket.dart';
import '../../domain/usecases/ambil_tiket_saya.dart';
import '../../domain/usecases/batalkan_pesanan.dart';
import '../../domain/usecases/buat_pesanan.dart';
import '../../domain/usecases/cek_status_pesanan.dart';
import '../../domain/usecases/hitung_total.dart';
import '../../domain/usecases/mulai_pembayaran.dart';

/// State tiket: info pembelian (jam server), pesanan, pembayaran payment gateway,
/// status terverifikasi, daftar tiket & riwayat transaksi.
class TicketViewModel extends BaseViewModel {
  final AmbilTiket _ambilTiket;
  final AmbilTiketSaya _ambilTiketSaya;
  final AmbilRiwayatTransaksi _ambilRiwayatTransaksi;
  final AmbilInfoPembelian _ambilInfoPembelian;
  final BuatPesanan _buatPesanan;
  final HitungTotal _hitungTotal;
  final MulaiPembayaran _mulaiPembayaran;
  final CekStatusPesanan _cekStatusPesanan;
  final BatalkanPesanan _batalkanPesanan;
  final AmbilPenggunaAktif _ambilPenggunaAktif;
  final SegarkanPenggunaAktif? _segarkanPengguna;
  final DateTime Function() _clock;

  PurchaseInfo? _info;
  bool _isLoadingInfo = false;
  String? _infoError;

  /// Selisih jam server - jam perangkat (hanya untuk tampilan hitung mundur).
  Duration _serverOffset = Duration.zero;

  List<Ticket> _tiketSaya = const [];
  List<Order> _riwayatTransaksi = const [];
  Order? _pesananSaatIni;
  Ticket? _tiketDetail;
  bool _isSubmittingOrder = false;
  bool _isStartingPayment = false;
  bool _isCheckingStatus = false;
  bool _isCancelling = false;
  bool _isLoadingDetail = false;
  String? _detailError;

  TicketViewModel({
    required this._ambilTiket,
    required this._ambilTiketSaya,
    required this._ambilRiwayatTransaksi,
    required this._ambilInfoPembelian,
    required this._buatPesanan,
    required this._hitungTotal,
    required this._mulaiPembayaran,
    required this._cekStatusPesanan,
    required this._batalkanPesanan,
    required this._ambilPenggunaAktif,
    this._segarkanPengguna,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  PurchaseInfo? get infoPembelian => _info;
  bool get isLoadingInfo => _isLoadingInfo;
  String? get infoError => _infoError;
  List<Ticket> get tiketSaya => _tiketSaya;
  List<Order> get riwayatTransaksi => _riwayatTransaksi;
  Order? get pesananSaatIni => _pesananSaatIni;
  Ticket? get tiketDetail => _tiketDetail;
  bool get isSubmittingOrder => _isSubmittingOrder;
  bool get isStartingPayment => _isStartingPayment;
  bool get isCheckingStatus => _isCheckingStatus;
  bool get isCancelling => _isCancelling;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailError => _detailError;

  /// Perkiraan jam server saat ini (untuk hitung mundur batas bayar).
  DateTime get waktuServer => _clock().add(_serverOffset);

  /// Tiket yang masih bisa dipakai (QR tampil): aktif atau re-entry hari ini.
  List<Ticket> get tiketAktif => _tiketSaya.where((t) => t.canShowQr).toList(growable: false);

  /// Sudah dipakai dan tanggal kunjungan lewat.
  List<Ticket> get tiketDigunakan =>
      _tiketSaya.where((t) => !t.canShowQr && t.usage == TicketUsage.checkedIn).toList(growable: false);

  List<Ticket> get tiketKedaluwarsa =>
      _tiketSaya.where((t) => !t.canShowQr && t.usage == TicketUsage.expired).toList(growable: false);

  List<Ticket> get tiketDibatalkan =>
      _tiketSaya.where((t) => t.usage == TicketUsage.cancelled).toList(growable: false);

  Ticket? get activeTicket => tiketAktif.isEmpty ? null : tiketAktif.first;

  TicketFormDefaults get formDefaults => TicketFormDefaults(
    visitorName: _ambilPenggunaAktif.execute()?.name ?? '',
  );

  /// Klasifikasi akun (LOKAL/TURIS) dari server — otomatis dari kode negara
  /// nomor telepon; pengguna tidak memilih. Null = belum diketahui.
  JenisPengguna? get jenisPengguna => _ambilPenggunaAktif.execute()?.jenisPengguna;

  /// Kategori tiket yang akan dipakai server untuk akun ini.
  String? get kategoriOtomatis => jenisPengguna?.kategoriTiket;

  Future<PurchaseInfo?> muatInfoPembelian({bool force = true}) async {
    _isLoadingInfo = true;
    _infoError = null;
    notifyListeners();
    // Klasifikasi terbaru (mis. setelah nomor telepon diganti).
    final segarkan = _segarkanPengguna;
    if (segarkan != null) {
      try {
        await segarkan.execute();
      } catch (_) {
        // Tetap pakai data sesi; server tetap menentukan saat membeli.
      }
    }
    final info = await runGuarded(() => _ambilInfoPembelian.execute(force: force), trackStatus: false);
    _isLoadingInfo = false;
    if (info != null) {
      _info = info;
      _serverOffset = info.schedule.serverTime.difference(_clock());
    } else {
      _infoError = errorMessage;
    }
    notifyListeners();
    return info;
  }

  /// Estimasi total (1 tiket) sesuai klasifikasi akun (null bila tidak
  /// tersedia / klasifikasi belum diketahui). Total final dihitung server.
  Future<int?> estimasiTotal() async {
    final category = kategoriOtomatis;
    if (category == null) return null;
    try {
      return await _hitungTotal.execute(category: category);
    } catch (_) {
      return null;
    }
  }

  Future<Order?> buatPesanan({
    required String visitorName,
    required DateTime? visitDate,
    required String visitTime,
  }) async {
    if (_isSubmittingOrder) return null;
    _isSubmittingOrder = true;
    notifyListeners();
    final order = await runGuarded(
      () => _buatPesanan.execute(
        visitorName: visitorName,
        visitDate: visitDate,
        visitTime: visitTime,
      ),
      trackStatus: false,
    );
    _isSubmittingOrder = false;
    if (order != null) _pesananSaatIni = order;
    // Jam pembelian bisa saja sudah tutup: segarkan info dari server, tetapi
    // pertahankan pesan galat dari server (mis. "waktu pembelian berakhir").
    if (order == null) {
      final pesan = errorMessage;
      await muatInfoPembelian();
      if (pesan != null) setError(pesan);
    }
    notifyListeners();
    return order;
  }

  /// "Kembali untuk mengubah pesanan": batalkan pesanan yang belum dibayar.
  Future<bool> batalkanPesanan(Order order) async {
    if (_isCancelling) return false;
    _isCancelling = true;
    notifyListeners();
    final updated = await runGuarded(() => _batalkanPesanan.execute(order), trackStatus: false);
    _isCancelling = false;
    if (updated != null && _pesananSaatIni?.code == order.code) _pesananSaatIni = updated;
    notifyListeners();
    return updated != null;
  }

  /// Membuat transaksi payment gateway; pesanan yang dikembalikan berisi URL pembayaran.
  Future<Order?> mulaiPembayaran(Order order, String? methodCode) async {
    if (_isStartingPayment) return null;
    _isStartingPayment = true;
    notifyListeners();
    final updated = await runGuarded(
      () => _mulaiPembayaran.execute(order: order, methodCode: methodCode),
      trackStatus: false,
    );
    _isStartingPayment = false;
    if (updated != null) _pesananSaatIni = updated;
    notifyListeners();
    return updated;
  }

  /// Status pembayaran yang diverifikasi backend.
  Future<OrderStatusResult?> cekStatus(String orderCode, {bool silent = false}) async {
    if (_isCheckingStatus) return null;
    _isCheckingStatus = true;
    if (!silent) notifyListeners();
    final result = await runGuarded(() => _cekStatusPesanan.execute(orderCode), trackStatus: false);
    _isCheckingStatus = false;
    if (result != null) {
      if (_pesananSaatIni == null || _pesananSaatIni!.code == orderCode) _pesananSaatIni = result.order;
      if (result.ticket != null) {
        _tiketDetail = result.ticket;
        // Tiket baru langsung muncul di Tiket Saya.
        final tickets = await runGuarded(_ambilTiketSaya.execute, trackStatus: false);
        if (tickets != null) _tiketSaya = tickets;
      }
    }
    notifyListeners();
    return result;
  }

  /// Tiket + riwayat transaksi.
  Future<void> ambilDataTiketSaya() async {
    final result = await runGuarded(
      () async => (await _ambilTiketSaya.execute(), await _ambilRiwayatTransaksi.execute()),
    );
    if (result != null) {
      _tiketSaya = result.$1;
      _riwayatTransaksi = result.$2;
    }
    notifyListeners();
  }

  Future<void> ambilDetailTiket(String ticketCode) async {
    _isLoadingDetail = true;
    _detailError = null;
    notifyListeners();
    final ticket = await runGuarded(() => _ambilTiket.execute(ticketCode: ticketCode), trackStatus: false);
    _isLoadingDetail = false;
    _tiketDetail = ticket;
    _detailError = ticket == null ? errorMessage : null;
    notifyListeners();
  }

  /// Dipanggil saat logout.
  void reset() {
    _info = null;
    _infoError = null;
    _tiketSaya = const [];
    _riwayatTransaksi = const [];
    _pesananSaatIni = null;
    _tiketDetail = null;
    _detailError = null;
    resetStatus();
    notifyListeners();
  }
}
