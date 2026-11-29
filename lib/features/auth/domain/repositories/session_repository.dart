import '../entities/user.dart';

/// Kontrak sesi aktif di layer domain. Fitur lain (tiket, admin, profil)
/// bergantung pada kontrak ini melalui use case, bukan pada implementasi
/// `SessionStore` di layer data.
abstract class SessionRepository {
  User? get currentUser;
}
