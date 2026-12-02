import '../../../../core/utils/validators.dart';
import '../repositories/auth_repository.dart';

class RegisterUser {
  static const minPasswordLength = 8;

  final AuthRepository repository;

  const RegisterUser({required this.repository});

  Future<void> execute({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    String languageCode = 'id',
  }) async {
    final isId = languageCode == 'id';
    final normalizedName = name.trim();
    final normalizedEmail = email.trim();
    final normalizedPhone = phone.trim();

    if (normalizedName.isEmpty || normalizedEmail.isEmpty || password.isEmpty) {
      throw ArgumentError(
        isId
            ? 'Mohon lengkapi formulir pendaftaran!'
            : 'Please complete the registration form!',
      );
    }
    if (!Validators.isValidEmail(normalizedEmail)) {
      throw ArgumentError(
        isId ? 'Format email tidak valid' : 'Invalid email format',
      );
    }
    if (normalizedPhone.isNotEmpty &&
        !Validators.isValidIntlPhone(normalizedPhone)) {
      throw ArgumentError(
        isId
            ? 'Nomor telepon tidak valid. Wajib diawali kode negara, mis. +62812xxxxxxx'
            : 'Invalid phone number. Must start with a country code, e.g. +62812xxxxxxx',
      );
    }
    if (password.length < minPasswordLength) {
      throw ArgumentError(
        isId
            ? 'Kata sandi minimal $minPasswordLength karakter'
            : 'Password must be at least $minPasswordLength characters',
      );
    }
    // Aturan sama dengan backend: kata sandi harus berisi huruf dan angka.
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      throw ArgumentError(
        isId
            ? 'Kata sandi harus mengandung huruf dan angka'
            : 'Password must contain letters and numbers',
      );
    }
    if (password != confirmPassword) {
      throw ArgumentError(
        isId ? 'Konfirmasi kata sandi tidak cocok!' : 'Passwords do not match!',
      );
    }

    await repository.register(
      name: normalizedName,
      email: normalizedEmail,
      phone: normalizedPhone,
      password: password,
    );
  }
}
