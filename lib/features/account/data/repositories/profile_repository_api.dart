import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone_classifier.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Profil dari backend: `GET /users/me` & `PUT /users/me`.
class ProfileRepositoryApi implements ProfileRepository {
  final ApiClient _client;

  const ProfileRepositoryApi(this._client);

  @override
  Future<Profile> getProfile() async =>
      ProfileModel.fromApiJson(ApiResponse.object(await _client.get(ApiEndpoints.profile)));

  @override
  Future<Profile> saveProfile(Profile profile) async {
    final response = await _client.put(
      ApiEndpoints.profile,
      body: ProfileModel.toApiJson(profile),
    );
    return ProfileModel.fromApiJson(ApiResponse.object(response));
  }

  // Tidak ada cache lokal; data selalu dari server.
  @override
  Future<void> clear() async {}
}

/// Pemetaan JSON profil backend <-> entitas domain.
class ProfileModel {
  const ProfileModel._();

  static Profile fromApiJson(Map<String, dynamic> json) => Profile(
    name: Json.string(json['nama_lengkap']),
    email: Json.string(json['email']),
    phone: Json.string(json['nomor_telepon']),
    birthDate: Json.calendarDate(json['tanggal_lahir']),
    domicile: Json.string(json['domisili']),
    jenisPengguna: JenisPengguna.fromApi(json['jenis_pengguna']),
  );

  static Map<String, dynamic> toApiJson(Profile profile) {
    final birthDate = profile.birthDate;
    return {
      'nama_lengkap': profile.name,
      'email': profile.email,
      // Nomor telepon wajib valid di server; kosong = tidak diubah.
      if (profile.phone.trim().isNotEmpty) 'nomor_telepon': profile.phone,
      'tanggal_lahir': birthDate == null ? null : Formatters.apiDate(birthDate),
      'domisili': profile.domicile,
    };
  }
}
