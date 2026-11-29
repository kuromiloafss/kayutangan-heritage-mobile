import '../entities/profile.dart';

abstract class ProfileRepository {
  Future<Profile> getProfile();

  Future<Profile> saveProfile(Profile profile);

  /// Membersihkan cache profil (dipanggil saat logout).
  Future<void> clear();
}
