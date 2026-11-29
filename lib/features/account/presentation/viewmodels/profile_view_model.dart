import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/profile.dart';
import '../../domain/usecases/ambil_profil.dart';
import '../../domain/usecases/ubah_profil.dart';

class ProfileViewModel extends BaseViewModel {
  final AmbilProfil _ambilProfil;
  final UbahProfil _ubahProfil;

  Profile? _profil;
  bool _isSaving = false;

  ProfileViewModel({required this._ambilProfil, required this._ubahProfil});

  Profile? get profil => _profil;
  bool get isSaving => _isSaving;

  Future<void> ambilDataProfil() async {
    final result = await runGuarded(_ambilProfil.execute);
    if (result != null) _profil = result;
    notifyListeners();
  }

  Future<bool> ubahDataProfil({
    required String name,
    required String email,
    required String phone,
    required DateTime? birthDate,
    required String domicile,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    final saved = await runGuarded(
      () => _ubahProfil.execute(
        profile: Profile(
          name: name,
          email: email,
          phone: phone,
          birthDate: birthDate,
          domicile: domicile,
        ),
      ),
      trackStatus: false,
    );
    _isSaving = false;
    if (saved != null) _profil = saved;
    notifyListeners();
    return saved != null;
  }

  /// Dipanggil saat logout agar data pengguna lama tidak tersisa.
  void reset() {
    _profil = null;
    resetStatus();
    notifyListeners();
  }
}
