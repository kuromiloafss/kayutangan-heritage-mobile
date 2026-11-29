import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user.dart';
import '../models/user_model.dart';

/// Komunikasi auth ke backend utama (lihat `backend-utama/README.md`):
/// - `POST /auth/login`    `{identifier, kata_sandi}` → `data: {token, user}`
/// - `POST /auth/register` `{nama_lengkap, email, nomor_telepon, kata_sandi}`
/// - `GET  /auth/me`       → `data: user` (memperbarui role/status terkini)
class AuthRemoteDataSource {
  final ApiClient _client;

  const AuthRemoteDataSource(this._client);

  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    final data = ApiResponse.object(
      await _client.post(
        ApiEndpoints.login,
        body: {'identifier': identifier, 'kata_sandi': password},
      ),
    );
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw const ParsingException(debugMessage: 'Missing access token');
    }
    return AuthSession(
      user: UserModel.fromApiJson(data['user']),
      accessToken: token,
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    ApiResponse.ensureSuccess(
      await _client.post(
        ApiEndpoints.register,
        body: {
          'nama_lengkap': name,
          'email': email,
          'nomor_telepon': phone,
          'kata_sandi': password,
        },
      ),
    );
  }

  Future<User> me() async =>
      UserModel.fromApiJson(ApiResponse.object(await _client.get(ApiEndpoints.me)));
}
