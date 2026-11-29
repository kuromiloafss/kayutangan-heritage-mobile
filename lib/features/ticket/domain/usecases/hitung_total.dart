import '../repositories/ticket_repository.dart';

/// Estimasi total untuk form: harga 1 tiket sesuai kategori (1 akun = 1 tiket
/// per tanggal kunjungan). Total final selalu dihitung backend.
class HitungTotal {
  final TicketRepository repository;

  const HitungTotal({required this.repository});

  Future<int> execute({required String category}) => repository.getPricePerTicket(category);
}
