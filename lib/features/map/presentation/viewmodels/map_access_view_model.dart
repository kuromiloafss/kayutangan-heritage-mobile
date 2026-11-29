import '../../../../core/presentation/base_view_model.dart';
import '../../../ticket/domain/entities/map_access.dart';
import '../../../ticket/domain/usecases/cek_akses_peta.dart';

/// Status hak akses fitur Maps. Hak akses SELALU berasal dari Backend Utama
/// (`GET /tiket/cek-akses`); endpoint peta di server juga menolak (403)
/// pengguna tanpa tiket valid, jadi state ini hanya untuk tampilan.
class MapAccessViewModel extends BaseViewModel {
  final CekAksesPeta _cekAksesPeta;

  MapAccess? _access;
  bool _checking = false;

  MapAccessViewModel({required this._cekAksesPeta});

  /// null = belum pernah dicek.
  MapAccess? get access => _access;
  bool get isChecking => _checking;

  /// Maps hanya dibuka bila server menyatakan akses tersedia.
  bool get granted => _access?.granted ?? false;
  bool get checked => _access != null;

  Future<MapAccess?> refresh() async {
    if (_checking) return _access;
    _checking = true;
    notifyListeners();
    final result = await runGuarded(_cekAksesPeta.execute, trackStatus: false);
    _checking = false;
    // Gagal mengecek (offline) -> akses tidak diberikan, tetapi status lama
    // yang sudah terverifikasi tetap dipakai sampai pengecekan berikutnya.
    if (result != null) _access = result;
    _access ??= MapAccess.denied;
    notifyListeners();
    return _access;
  }

  void reset() {
    _access = null;
    resetStatus();
    notifyListeners();
  }
}
