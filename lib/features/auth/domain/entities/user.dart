import '../../../../core/utils/phone_classifier.dart';

/// Peran pengguna. Menentukan akses fitur (misal kamera hanya untuk admin).
enum UserRole {
  visitor,
  admin;

  static UserRole fromValue(String? value) =>
      value?.trim().toLowerCase() == 'admin'
      ? UserRole.admin
      : UserRole.visitor;
}

/// Entitas pengguna yang sedang login.
///
/// Kata sandi sengaja TIDAK disimpan di entitas domain agar tidak ikut
/// tersimpan / terbawa ke layer presentasi.
class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;

  /// Klasifikasi LOKAL/TURIS dari kode negara nomor telepon. Dihitung &
  /// disimpan BACKEND (bukan pilihan pengguna, bukan role). Null = belum
  /// diketahui (akun lama yang belum diklasifikasikan server).
  final JenisPengguna? jenisPengguna;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = UserRole.visitor,
    this.jenisPengguna,
  });

  bool get isAdmin => role == UserRole.admin;
}
