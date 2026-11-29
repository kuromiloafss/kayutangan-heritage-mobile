import '../repositories/auth_repository.dart';
import '../repositories/device_repository.dart';

/// Logout: lepaskan perangkat dari notifikasi (selagi token masih berlaku),
/// lalu hapus sesi lokal. Kegagalan melepas perangkat tidak boleh
/// menggagalkan logout.
class LogoutUser {
  final AuthRepository repository;
  final DeviceRepository deviceRepository;

  const LogoutUser({required this.repository, required this.deviceRepository});

  Future<void> execute({String? deviceToken}) async {
    final token = deviceToken?.trim() ?? '';
    if (token.isNotEmpty) {
      try {
        await deviceRepository.unregister(token);
      } on Exception {
        // Abaikan: server akan membersihkan token tidak valid saat mengirim.
      }
    }
    await repository.logout();
  }
}
