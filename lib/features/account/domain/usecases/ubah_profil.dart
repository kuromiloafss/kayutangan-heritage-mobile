import '../../../../core/utils/validators.dart';
import '../entities/profile.dart';
import '../repositories/profile_repository.dart';

class UbahProfil {
  final ProfileRepository repository;
  final DateTime Function() clock;

  const UbahProfil({required this.repository, this.clock = DateTime.now});

  Future<Profile> execute({required Profile profile}) async {
    if (profile.name.trim().isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi');
    }
    if (!Validators.isValidEmail(profile.email)) {
      throw ArgumentError('Format email tidak valid');
    }
    // Kosong = nomor tidak diubah. Nomor baru wajib berkode negara (+62…).
    if (profile.phone.trim().isNotEmpty &&
        !Validators.isValidIntlPhone(profile.phone)) {
      throw ArgumentError(
        'Nomor telepon tidak valid. Wajib diawali kode negara, mis. +62812xxxxxxx',
      );
    }
    final birthDate = profile.birthDate;
    if (birthDate != null && birthDate.isAfter(clock())) {
      throw ArgumentError('Tanggal lahir tidak boleh di masa depan');
    }
    if (profile.domicile.trim().length > 100) {
      throw ArgumentError('Domisili maksimal 100 karakter');
    }

    return repository.saveProfile(
      Profile(
        name: profile.name.trim(),
        email: profile.email.trim(),
        phone: profile.phone.trim(),
        birthDate: profile.birthDate,
        domicile: profile.domicile.trim(),
      ),
    );
  }
}
