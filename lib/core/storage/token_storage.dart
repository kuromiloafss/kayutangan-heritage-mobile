import 'secure_storage.dart';

/// Pengelolaan token autentikasi. Token hanya disimpan di [SecureStorage],
/// tidak pernah di SharedPreferences ataupun log.
class TokenStorage {
  static const _accessTokenKey = 'auth.access_token';

  final SecureStorage _storage;

  const TokenStorage(this._storage);

  Future<String?> readAccessToken() => _storage.read(_accessTokenKey);

  Future<void> saveAccessToken(String token) =>
      _storage.write(_accessTokenKey, token);

  Future<void> clear() => _storage.delete(_accessTokenKey);
}
