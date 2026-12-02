import '../entities/user.dart';
import '../repositories/auth_repository.dart';

/// Menyegarkan pengguna aktif dari server (role & klasifikasi LOKAL/TURIS
/// terbaru). Dipakai sebelum membeli tiket agar kategori selalu mutakhir.
class SegarkanPenggunaAktif {
  final AuthRepository repository;

  const SegarkanPenggunaAktif({required this.repository});

  Future<User?> execute() => repository.refreshUser();
}
