import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Memulihkan sesi tersimpan saat aplikasi dibuka kembali.
class PulihkanSesi {
  final AuthRepository repository;

  const PulihkanSesi({required this.repository});

  Future<AuthSession?> execute() => repository.restoreSession();
}
