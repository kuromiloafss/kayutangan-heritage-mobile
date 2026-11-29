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

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = UserRole.visitor,
  });

  bool get isAdmin => role == UserRole.admin;
}
