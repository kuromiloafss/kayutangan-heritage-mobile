import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/rekomendasi_terdekat.dart';
import '../../domain/repositories/user_location_repository.dart' show LocationAccess;
import '../../domain/usecases/ambil_rekomendasi_terdekat.dart';
import '../../domain/usecases/buka_pengaturan_lokasi.dart';
import '../../domain/usecases/pantau_lokasi_pengguna.dart';
import '../../domain/usecases/periksa_akses_lokasi.dart';

enum SumberLokasi { gps, manual }

/// Rekomendasi AI tempat terdekat. Koordinat GPS hanya dibaca SETELAH izin
/// diberikan; bila ditolak/tidak tersedia pengguna dapat memilih lokasi di
/// peta (manual). Lokasi tidak disimpan di perangkat maupun server.
class NearbyRecommendationViewModel extends BaseViewModel {
  final PeriksaAksesLokasi _periksaAksesLokasi;
  final PantauLokasiPengguna _pantauLokasiPengguna;
  final BukaPengaturanLokasi _bukaPengaturanLokasi;
  final AmbilRekomendasiTerdekat _ambilRekomendasi;

  NearbyRecommendationViewModel({
    required this._periksaAksesLokasi,
    required this._pantauLokasiPengguna,
    required this._bukaPengaturanLokasi,
    required this._ambilRekomendasi,
  });

  GeoPoint? _lokasi;
  SumberLokasi? _sumber;
  LocationAccess? _akses;
  bool _gpsGagal = false;
  bool _memintaLokasi = false;
  bool _modePilihManual = false;
  GeoPoint? _draftManual;
  int _radius = 1500;
  String _preferensi = '';
  RekomendasiTerdekat? _hasil;
  bool _memuat = false;
  String? _error;
  int _request = 0;

  GeoPoint? get lokasi => _lokasi;
  SumberLokasi? get sumber => _sumber;
  LocationAccess? get akses => _akses;
  bool get gpsGagal => _gpsGagal;
  bool get memintaLokasi => _memintaLokasi;
  bool get modePilihManual => _modePilihManual;
  GeoPoint? get draftManual => _draftManual;
  int get radius => _radius;
  String get preferensi => _preferensi;
  RekomendasiTerdekat? get hasil => _hasil;
  bool get memuat => _memuat;
  String? get error => _error;

  /// GPS ditolak / mati / gagal → tampilkan opsi lokasi manual.
  bool get perluLokasiManual =>
      _lokasi == null && (_gpsGagal || (_akses != null && _akses != LocationAccess.granted));

  /// Minta izin & ambil posisi GPS, lalu muat rekomendasi.
  Future<void> gunakanGps() async {
    if (_memintaLokasi) return;
    _memintaLokasi = true;
    _gpsGagal = false;
    notifyListeners();
    try {
      _akses = await _periksaAksesLokasi.execute();
      if (_akses == LocationAccess.granted) {
        final posisi = await _pantauLokasiPengguna.posisiSaatIni();
        _lokasi = posisi;
        _sumber = SumberLokasi.gps;
      }
    } catch (_) {
      _gpsGagal = true;
    }
    _memintaLokasi = false;
    notifyListeners();
    if (_lokasi != null && _sumber == SumberLokasi.gps) await muatRekomendasi();
  }

  // ---- lokasi manual (pilih di peta) ----

  void mulaiPilihManual() {
    _modePilihManual = true;
    _draftManual = _lokasi;
    notifyListeners();
  }

  void setDraftManual(GeoPoint titik) {
    _draftManual = titik;
    notifyListeners();
  }

  /// Batal: keluar dari mode pilih tanpa mengubah lokasi yang dipakai.
  void batalPilihManual() {
    _modePilihManual = false;
    _draftManual = null;
    notifyListeners();
  }

  Future<void> konfirmasiManual() async {
    final titik = _draftManual;
    if (titik == null) return;
    _lokasi = titik;
    _sumber = SumberLokasi.manual;
    _modePilihManual = false;
    _draftManual = null;
    notifyListeners();
    await muatRekomendasi();
  }

  Future<void> setRadius(int radius) async {
    if (radius == _radius) return;
    _radius = radius;
    notifyListeners();
    if (_lokasi != null) await muatRekomendasi();
  }

  void setPreferensi(String value) => _preferensi = value;

  Future<void> muatRekomendasi() async {
    final lokasi = _lokasi;
    if (lokasi == null) return;
    final request = ++_request;
    _memuat = true;
    _error = null;
    notifyListeners();
    final hasil = await runGuarded(
      () => _ambilRekomendasi.execute(lokasi: lokasi, radiusMeter: _radius, preferensi: _preferensi),
      trackStatus: false,
    );
    if (request != _request) return;
    _memuat = false;
    if (hasil != null) {
      _hasil = hasil;
    } else {
      _error = errorMessage;
    }
    notifyListeners();
  }

  Future<void> bukaPengaturanAplikasi() => _bukaPengaturanLokasi.aplikasi();

  Future<void> bukaPengaturanLokasi() => _bukaPengaturanLokasi.layananLokasi();

  @override
  void dispose() {
    _request++;
    super.dispose();
  }
}
