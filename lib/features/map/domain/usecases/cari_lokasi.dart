import '../entities/pencarian.dart';
import '../repositories/pencarian_repository.dart';

/// Pencarian di peta: tempat resmi Kayutangan diprioritaskan, lokasi umum
/// dipisah. Kata kunci < 2 huruf tidak dikirim.
class CariLokasi {
  static const minLength = 2;

  final PencarianRepository repository;

  const CariLokasi({required this.repository});

  Future<HasilPencarian> execute(String query) async {
    final q = query.trim();
    if (q.length < minLength) return HasilPencarian(query: q);
    return repository.cari(q);
  }
}
