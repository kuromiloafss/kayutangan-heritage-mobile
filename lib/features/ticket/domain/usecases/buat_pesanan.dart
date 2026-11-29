import '../entities/order.dart';
import '../repositories/ticket_repository.dart';
import 'hitung_total.dart';

/// Membuat pesanan. Validasi di sini hanya untuk umpan balik cepat; tanggal,
/// jam pembelian, harga, dan total selalu divalidasi ulang oleh backend.
class BuatPesanan {
  static final _timePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  final TicketRepository repository;
  final HitungTotal hitungTotal;

  const BuatPesanan({required this.repository, required this.hitungTotal});

  Future<Order> execute({
    required String visitorName,
    required DateTime? visitDate,
    required String visitTime,
    required String category,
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
    if (!VisitorCategory.values.contains(category)) {
      throw ArgumentError('Kategori pengunjung tidak valid.');
    }
    await hitungTotal.execute(category: category);

    return repository.createOrder(
      OrderRequest(
        visitorName: name,
        visitDate: DateTime(visitDate.year, visitDate.month, visitDate.day),
        visitTime: visitTime.trim(),
        category: category,
      ),
    );
  }
}
