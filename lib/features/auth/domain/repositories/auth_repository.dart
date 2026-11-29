import '../entities/auth_session.dart';

abstract class AuthRepository {
  /// [identifier] berupa email (atau nomor telepon pada mode mock).
  Future<AuthSession> login({
    required String identifier,
    required String password,
  });

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// Memulihkan sesi tersimpan saat aplikasi dibuka kembali.
  Future<AuthSession?> restoreSession();

  Future<void> logout();
}
