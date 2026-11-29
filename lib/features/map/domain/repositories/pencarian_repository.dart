import '../entities/pencarian.dart';

abstract class PencarianRepository {
  /// Cari tempat resmi (nama & kategori) dan lokasi umum.
  Future<HasilPencarian> cari(String query);
}
