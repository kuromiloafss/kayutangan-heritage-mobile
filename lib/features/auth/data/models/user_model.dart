import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/phone_classifier.dart';
import '../../domain/entities/user.dart';

/// Model data (DTO) pengguna: memisahkan format JSON backend
/// (`nama_lengkap`, `nomor_telepon`, ...) dari entitas domain.
class UserModel {
  const UserModel._();

  /// Respons `POST /auth/login` -> field `data`.
  static User fromApiJson(Object? json) {
    if (json is! Map) {
      throw const ParsingException(debugMessage: 'Invalid user payload');
    }
    final id = json['id'];
    final email = json['email'];
    if (id == null || email is! String) {
      throw const ParsingException(debugMessage: 'Missing user id/email');
    }
    return User(
      id: id.toString(),
      name: (json['nama_lengkap'] as String?)?.trim() ?? '',
      email: email,
      phone: (json['nomor_telepon'] as String?)?.trim() ?? '',
      // Backend belum mengirim role; default visitor (least privilege).
      role: UserRole.fromValue(json['role'] as String?),
      jenisPengguna: JenisPengguna.fromApi(json['jenis_pengguna']),
    );
  }

  /// Format penyimpanan sesi lokal (secure storage).
  static Map<String, dynamic> toStorageJson(User user) => {
    'id': user.id,
    'name': user.name,
    'email': user.email,
    'phone': user.phone,
    'role': user.role.name,
    'jenis_pengguna': user.jenisPengguna?.apiValue,
  };

  static User? fromStorageJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final email = json['email'];
    if (id is! String || email is! String) return null;
    return User(
      id: id,
      name: json['name'] as String? ?? '',
      email: email,
      phone: json['phone'] as String? ?? '',
      role: UserRole.fromValue(json['role'] as String?),
      jenisPengguna: JenisPengguna.fromApi(json['jenis_pengguna']),
    );
  }
}
