import 'dart:convert';

import '../../../../core/utils/phone_classifier.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/session_local_datasource.dart';
import '../session/session_store.dart';

/// Repository auth mock (in-memory) untuk mode `USE_MOCK_DATA=true`.
///
/// - Akun hanya hidup selama aplikasi berjalan; tidak ada akun bawaan
///   ataupun kredensial hardcoded.
/// - Sesi tetap disimpan di secure storage agar alur restore-session
///   dapat diuji.
/// - Role admin hanya diberikan bila email sama dengan `MOCK_ADMIN_EMAIL`.
class AuthRepositoryMock implements AuthRepository {
  final SessionLocalDataSource _local;
  final SessionStore _sessionStore;
  final String _adminEmail;
  final Map<String, _MockAccount> _accounts = {};
  int _nextId = 1;

  AuthRepositoryMock({
    required this._local,
    required this._sessionStore,
    String adminEmail = '',
  }) : _adminEmail = adminEmail.trim().toLowerCase();

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    final normalized = identifier.trim().toLowerCase();
    _MockAccount? account;
    for (final candidate in _accounts.values) {
      if (candidate.user.email.toLowerCase() == normalized ||
          candidate.user.phone.toLowerCase() == normalized) {
        account = candidate;
        break;
      }
    }
    if (account == null) {
      throw StateError('Akun tidak ditemukan');
    }
    if (account.passwordDigest != _digest(password)) {
      throw StateError('Kata sandi salah');
    }

    final session = AuthSession(user: account.user);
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
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw StateError('Email sudah terdaftar');
    }
    final user = User(
      id: 'mock-${_nextId++}',
      name: name,
      email: email,
      phone: phone,
      role: _adminEmail.isNotEmpty && key == _adminEmail
          ? UserRole.admin
          : UserRole.visitor,
      // Sama seperti backend: dihitung dari kode negara, bukan pilihan.
      jenisPengguna: PhoneClassifier.analisis(phone).jenis,
    );
    _accounts[key] = _MockAccount(
      user: user,
      passwordDigest: _digest(password),
    );
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final session = await _local.read();
    if (session != null) _sessionStore.setUser(session.user);
    return session;
  }

  @override
  Future<User?> refreshUser() async => _sessionStore.currentUser;

  @override
  Future<void> logout() async {
    await _local.clear();
    _sessionStore.clear();
  }

  /// Mock tidak menyimpan password mentah di memori. Ini BUKAN hashing
  /// produksi — hashing sesungguhnya dilakukan backend (bcrypt).
  String _digest(String password) =>
      base64Encode(utf8.encode('mock::$password'));
}

class _MockAccount {
  final User user;
  final String passwordDigest;

  const _MockAccount({required this.user, required this.passwordDigest});
}
