import '../localization/app_language.dart';
import 'phone_classifier.dart';

/// Validator form yang dipakai ulang di seluruh halaman.
/// Mengembalikan `null` bila valid (kontrak `FormField.validator`).
///
/// Catatan: validasi frontend hanya untuk UX, BUKAN pengganti validasi &
/// otorisasi di backend.
class Validators {
  const Validators._();

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
  static final _phonePattern = RegExp(r'^\+?[0-9]{9,15}$');

  static bool isValidEmail(String value) =>
      _emailPattern.hasMatch(value.trim());

  /// Format longgar (dipakai untuk LOGIN: akun lama masih menyimpan 08…).
  static bool isValidPhone(String value) =>
      _phonePattern.hasMatch(value.replaceAll(RegExp(r'[\s-]'), ''));

  /// Nomor baru (daftar / ubah nomor): WAJIB berkode negara & valid.
  static bool isValidIntlPhone(String value) =>
      PhoneClassifier.analisis(value).ok;

  static String? required(String? value, {required String fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return AppLanguage.t('$fieldName wajib diisi', '$fieldName is required');
    }
    return null;
  }

  static String? email(String? value) {
    final requiredError = required(value, fieldName: 'Email');
    if (requiredError != null) return requiredError;
    if (!isValidEmail(value!)) {
      return AppLanguage.t('Format email tidak valid', 'Invalid email format');
    }
    return null;
  }

  static String? emailOrPhone(String? value) {
    final requiredError = required(
      value,
      fieldName: AppLanguage.t('Email atau nomor telepon', 'Email or phone'),
    );
    if (requiredError != null) return requiredError;
    final input = value!.trim();
    if (input.contains('@')) return email(input);
    if (!isValidPhone(input)) {
      return AppLanguage.t('Nomor telepon tidak valid', 'Invalid phone number');
    }
    return null;
  }

  static String? phone(String? value, {bool isRequired = true}) {
    if (value == null || value.trim().isEmpty) {
      return isRequired
          ? AppLanguage.t(
              'Nomor telepon wajib diisi',
              'Phone number is required',
            )
          : null;
    }
    return phoneError(PhoneClassifier.analisis(value));
  }

  /// Pesan error untuk hasil [PhoneClassifier.analisis] (null bila valid).
  /// Nomor WAJIB diawali kode negara (+62…, +60…, dst.).
  static String? phoneError(HasilNomorTelepon hasil) {
    if (hasil.ok) return null;
    switch (hasil.pesan) {
      case 'kosong':
        return AppLanguage.t(
          'Nomor telepon wajib diisi',
          'Phone number is required',
        );
      case 'tanpa_kode':
        return AppLanguage.t(
          'Wajib diawali kode negara, mis. +62812xxxxxxx',
          'Must start with a country code, e.g. +62812xxxxxxx',
        );
      case 'karakter':
        return AppLanguage.t(
          'Hanya boleh berisi angka setelah kode negara',
          'Only digits are allowed after the country code',
        );
      case 'panjang':
        return AppLanguage.t(
          'Nomor telepon terlalu panjang',
          'Phone number is too long',
        );
      case 'kode_tidak_dikenal':
        return AppLanguage.t(
          'Kode negara tidak dikenali',
          'Unknown country code',
        );
      default:
        return AppLanguage.t(
          'Nomor tidak valid untuk kode negara +${hasil.kodeNegara}',
          'Invalid number for country code +${hasil.kodeNegara}',
        );
    }
  }

  static String? name(String? value) {
    final requiredError = required(
      value,
      fieldName: AppLanguage.t('Nama', 'Name'),
    );
    if (requiredError != null) return requiredError;
    final trimmed = value!.trim();
    if (trimmed.length < 3) {
      return AppLanguage.t(
        'Nama minimal 3 karakter',
        'Name must be at least 3 characters',
      );
    }
    if (trimmed.length > 100) {
      return AppLanguage.t(
        'Nama maksimal 100 karakter',
        'Name must be at most 100 characters',
      );
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppLanguage.t('Kata sandi wajib diisi', 'Password is required');
    }
    return null;
  }

  /// Aturan kata sandi baru: minimal 8 karakter, mengandung huruf & angka.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppLanguage.t('Kata sandi wajib diisi', 'Password is required');
    }
    if (value.length < 8) {
      return AppLanguage.t(
        'Kata sandi minimal 8 karakter',
        'Password must be at least 8 characters',
      );
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return AppLanguage.t(
        'Kata sandi harus mengandung huruf dan angka',
        'Password must contain letters and numbers',
      );
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return AppLanguage.t(
        'Konfirmasi kata sandi wajib diisi',
        'Please confirm your password',
      );
    }
    if (value != password) {
      return AppLanguage.t(
        'Konfirmasi kata sandi tidak cocok',
        'Passwords do not match',
      );
    }
    return null;
  }
}
