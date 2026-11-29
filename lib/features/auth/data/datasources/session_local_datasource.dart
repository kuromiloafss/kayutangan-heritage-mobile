import 'dart:convert';

import '../../../../core/storage/secure_storage.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_session.dart';
import '../models/user_model.dart';

/// Menyimpan sesi login di secure storage (Keystore/Keychain).
class SessionLocalDataSource {
  static const _sessionKey = 'auth.session_user';

  final SecureStorage _storage;
  final TokenStorage _tokenStorage;

  const SessionLocalDataSource({
    required this._storage,
    required this._tokenStorage,
  });

  Future<void> save(AuthSession session) async {
    await _storage.write(
      _sessionKey,
      jsonEncode(UserModel.toStorageJson(session.user)),
    );
    final token = session.accessToken;
    if (token != null && token.isNotEmpty) {
      await _tokenStorage.saveAccessToken(token);
    }
  }

  Future<AuthSession?> read() async {
    final raw = await _storage.read(_sessionKey);
    if (raw == null) return null;
    try {
      final user = UserModel.fromStorageJson(jsonDecode(raw));
      if (user == null) {
        await clear();
        return null;
      }
      return AuthSession(
        user: user,
        accessToken: await _tokenStorage.readAccessToken(),
      );
    } on FormatException {
      await clear();
      return null;
    }
  }

  Future<void> clear() async {
    await _storage.delete(_sessionKey);
    await _tokenStorage.clear();
  }
}
