import 'user.dart';

/// Sesi login aktif. [accessToken] opsional karena backend saat ini belum
/// mengembalikan token (lihat docs/BACKEND_INTEGRATION.md).
class AuthSession {
  final User user;
  final String? accessToken;

  const AuthSession({required this.user, this.accessToken});
}
