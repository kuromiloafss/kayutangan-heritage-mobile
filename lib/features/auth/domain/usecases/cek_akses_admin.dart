import '../repositories/session_repository.dart';

/// Aturan akses fitur admin di sisi klien (kamera dokumentasi, scan tiket).
/// Ini hanya untuk UX; otorisasi final selalu divalidasi backend.
class CekAksesAdmin {
  final SessionRepository repository;

  const CekAksesAdmin({required this.repository});

  bool execute() => repository.currentUser?.isAdmin ?? false;
}
