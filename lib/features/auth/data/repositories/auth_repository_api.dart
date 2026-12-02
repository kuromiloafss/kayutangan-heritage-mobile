import '../../../../core/error/app_exception.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/session_local_datasource.dart';
import '../session/session_store.dart';

/// Implementasi auth yang terhubung ke REST API backend utama.
class AuthRepositoryApi implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final SessionLocalDataSource _local;
  final SessionStore _sessionStore;

  const AuthRepositoryApi({
    required this._remote,
    required this._local,
    required this._sessionStore,
  });

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    // Backend menerima email maupun nomor telepon sebagai identifier.
    final session = await _remote.login(
      identifier: identifier,
      password: password,
    );
    await _local.save(session);
    _sessionStore.setUser(session.user);
    return session;
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    return _remote.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );
  }

  /// Sesi tersimpan dipakai bila token masih ada. Data pengguna (role,
  /// status akun) disegarkan dari `GET /auth/me`; bila server menolak token,
  /// sesi lokal dihapus. Saat offline, sesi lokal tetap dipakai.
  @override
  Future<AuthSession?> restoreSession() async {
    final stored = await _local.read();
    if (stored == null) return null;
    final token = stored.accessToken;
    if (token == null || token.isEmpty) {
      // Sesi lama (sebelum backend memakai token) tidak bisa dipakai lagi.
      await _local.clear();
      return null;
    }

    _sessionStore.setUser(stored.user);
    try {
      final fresh = AuthSession(user: await _remote.me(), accessToken: token);
      await _local.save(fresh);
      _sessionStore.setUser(fresh.user);
      return fresh;
    } on UnauthorizedException {
      await logout();
      return null;
    } on ForbiddenException {
      await logout();
      return null;
    } on AppException {
      return stored;
    }
  }

  @override
  Future<User?> refreshUser() async {
    final stored = await _local.read();
    final token = stored?.accessToken;
    if (stored == null || token == null || token.isEmpty) {
      return _sessionStore.currentUser;
    }
    try {
      final fresh = AuthSession(user: await _remote.me(), accessToken: token);
      await _local.save(fresh);
      _sessionStore.setUser(fresh.user);
      return fresh.user;
    } on AppException {
      return _sessionStore.currentUser;
    }
  }

  @override
  Future<void> logout() async {
    await _local.clear();
    _sessionStore.clear();
  }
}
