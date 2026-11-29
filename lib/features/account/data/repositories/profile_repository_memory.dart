import '../../../auth/data/session/session_store.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Repository profil sementara (in-memory).
///
/// Backend belum menyediakan endpoint profil (GET/PUT), sehingga profil
/// diinisialisasi dari data pengguna yang sedang login dan perubahan hanya
/// bertahan selama aplikasi berjalan. Lihat docs/BACKEND_INTEGRATION.md.
class ProfileRepositoryMemory implements ProfileRepository {
  final SessionStore _sessionStore;
  final Map<String, Profile> _profiles = {};

  ProfileRepositoryMemory({required this._sessionStore});

  @override
  Future<Profile> getProfile() async {
    final user = _sessionStore.currentUser;
    if (user == null) {
      throw StateError('Silakan masuk untuk melihat profil');
    }
    return _profiles[user.id] ??= Profile(
      name: user.name,
      email: user.email,
      phone: user.phone,
    );
  }

  @override
  Future<Profile> saveProfile(Profile profile) async {
    final user = _sessionStore.currentUser;
    if (user == null) {
      throw StateError('Silakan masuk untuk mengubah profil');
    }
    _profiles[user.id] = profile;
    return profile;
  }

  @override
  Future<void> clear() async => _profiles.clear();
}
