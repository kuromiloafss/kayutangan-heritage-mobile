import '../repositories/device_repository.dart';
import '../repositories/session_repository.dart';

/// Mendaftarkan ID registrasi FCM perangkat ke backend untuk pengguna yang
/// sedang login. Tidak melakukan apa pun bila belum login.
class DaftarkanPerangkat {
  final DeviceRepository repository;
  final SessionRepository sessionRepository;

  const DaftarkanPerangkat({
    required this.repository,
    required this.sessionRepository,
  });

  Future<bool> execute({required String? deviceToken}) async {
    final token = deviceToken?.trim() ?? '';
    if (token.isEmpty || sessionRepository.currentUser == null) return false;
    await repository.register(token);
    return true;
  }
}
