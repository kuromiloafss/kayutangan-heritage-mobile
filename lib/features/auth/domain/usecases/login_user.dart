import '../../../../core/utils/validators.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class LoginUser {
  final AuthRepository repository;

  const LoginUser({required this.repository});

  Future<AuthSession> execute({
    required String identifier,
    required String password,
    String languageCode = 'id',
  }) async {
    final isId = languageCode == 'id';
    final normalizedIdentifier = identifier.trim();
    if (normalizedIdentifier.isEmpty) {
      throw ArgumentError(
        isId
            ? 'Email atau nomor telepon wajib diisi'
            : 'Email or phone number is required',
      );
    }
    if (password.isEmpty) {
      throw ArgumentError(
        isId ? 'Kata sandi wajib diisi' : 'Password is required',
      );
    }
    if (normalizedIdentifier.contains('@') &&
        !Validators.isValidEmail(normalizedIdentifier)) {
      throw ArgumentError(
        isId ? 'Format email tidak valid' : 'Invalid email format',
      );
    }

    return repository.login(
      identifier: normalizedIdentifier,
      password: password,
    );
  }
}
