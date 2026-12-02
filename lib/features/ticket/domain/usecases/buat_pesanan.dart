import '../entities/order.dart';
import '../repositories/ticket_repository.dart';

/// Membuat pesanan. Validasi di sini hanya untuk umpan balik cepat; tanggal,
/// jam pembelian, kategori (Lokal/Turis dari nomor telepon akun), harga, dan
/// total selalu ditentukan/divalidasi ulang oleh backend.
class BuatPesanan {
  static final _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  final TicketRepository repository;

  const BuatPesanan({required this.repository});

  Future<Order> execute({
    required String visitorName,
    required DateTime? visitDate,
    required String visitTime,
  }) async {
    final name = visitorName.trim();
    if (name.length < 3) {
      throw ArgumentError('Nama pengunjung minimal 3 karakter.');
    }
    if (visitDate == null) {
      throw ArgumentError('Tanggal kunjungan wajib diisi.');
    }
    if (_timePattern.firstMatch(visitTime.trim()) == null) {
      throw ArgumentError('Waktu kunjungan wajib diisi.');
    }

    return repository.createOrder(
      OrderRequest(
        visitorName: name,
        visitDate: DateTime(visitDate.year, visitDate.month, visitDate.day),
        visitTime: visitTime.trim(),
      ),
    );
  }
}
