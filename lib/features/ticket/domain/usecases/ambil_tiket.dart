import '../entities/ticket.dart';
import '../repositories/ticket_repository.dart';

class AmbilTiket {
  final TicketRepository repository;

  const AmbilTiket({required this.repository});

  Future<Ticket> execute({required String ticketCode}) async {
    final code = ticketCode.trim();
    if (code.isEmpty) {
      throw ArgumentError('Kode tiket tidak boleh kosong.');
    }

    final ticket = await repository.getTicketByCode(code);
    if (ticket == null) {
      throw StateError('Tiket tidak ditemukan.');
    }
    return ticket;
  }
}
