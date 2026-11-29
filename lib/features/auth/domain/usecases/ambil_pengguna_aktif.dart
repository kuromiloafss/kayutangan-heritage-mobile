import '../entities/user.dart';
import '../repositories/session_repository.dart';

/// Pengguna yang sedang login (null bila belum login).
class AmbilPenggunaAktif {
  final SessionRepository repository;

  const AmbilPenggunaAktif({required this.repository});

  User? execute() => repository.currentUser;
}
