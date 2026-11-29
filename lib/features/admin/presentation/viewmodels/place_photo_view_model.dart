import '../../../../core/localization/app_language.dart';
import '../../../../core/presentation/base_view_model.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../auth/domain/usecases/cek_akses_admin.dart';
import '../../../category/domain/entities/place.dart';
import '../../../map/domain/usecases/ambil_titik_tour.dart';
import '../../domain/entities/place_photo_submission.dart';
import '../../domain/usecases/ambil_foto_tempat.dart';
import '../../domain/usecases/ambil_lokasi_foto.dart';
import '../../domain/usecases/ambil_riwayat_foto.dart';
import '../../domain/usecases/kirim_foto_tempat.dart';

/// State halaman dokumentasi foto (khusus admin): pilih tempat, ambil foto,
/// pratinjau, ambil ulang, lampirkan lokasi, kirim.
/// Hanya menyimpan state dan memanggil use case.
class PlacePhotoViewModel extends BaseViewModel {
  final AmbilTitikTour _ambilTempat;
  final AmbilFotoTempat _ambilFotoTempat;
  final AmbilLokasiFoto _ambilLokasiFoto;
  final KirimFotoTempat _kirimFotoTempat;
  final AmbilRiwayatFoto _ambilRiwayatFoto;
  final CekAksesAdmin _cekAksesAdmin;

  List<Place> _places = const [];
  Place? _selectedPlace;
  CapturedPhoto? _photo;
  CameraFailure? _cameraFailure;
  Coordinates? _coordinates;
  LocationAccess? _locationIssue;
  bool _isCapturing = false;
  bool _isLocating = false;
  bool _isSubmitting = false;
  List<PlacePhotoSubmission> _submissions = const [];

  PlacePhotoViewModel({
    required this._ambilTempat,
    required this._ambilFotoTempat,
    required this._ambilLokasiFoto,
    required this._kirimFotoTempat,
    required this._ambilRiwayatFoto,
    required this._cekAksesAdmin,
  });

  bool get isAdmin => _cekAksesAdmin.execute();
  List<Place> get places => _places;
  Place? get selectedPlace => _selectedPlace;
  CapturedPhoto? get photo => _photo;
  CameraFailure? get cameraFailure => _cameraFailure;
  Coordinates? get coordinates => _coordinates;
  LocationAccess? get locationIssue => _locationIssue;
  bool get isCapturing => _isCapturing;
  bool get isLocating => _isLocating;
  bool get isSubmitting => _isSubmitting;
  List<PlacePhotoSubmission> get submissions => _submissions;

  bool get canSubmit =>
      _photo != null && _selectedPlace != null && !_isSubmitting;

  Future<void> load() async {
    final result = await runGuarded(() async {
      final places = await _ambilTempat.execute();
      final submissions = await _ambilRiwayatFoto.execute();
      return (places: places, submissions: submissions);
    });
    if (result != null) {
      _places = result.places;
      _submissions = result.submissions;
      _selectedPlace ??= _places.isEmpty ? null : _places.first;
    }
    notifyListeners();
  }

  void selectPlace(Place? place) {
    _selectedPlace = place;
    notifyListeners();
  }

  Future<void> capturePhoto() async {
    if (_isCapturing || !isAdmin) return;
    _isCapturing = true;
    _cameraFailure = null;
    clearError();
    notifyListeners();

    final result = await runGuarded(
      () => _ambilFotoTempat.execute(isAdmin: isAdmin),
      trackStatus: false,
    );
    _isCapturing = false;
    if (result != null) {
      if (result.isSuccess) {
        _photo = result.photo;
        _coordinates = null;
        _locationIssue = null;
      } else if (result.failure != CameraFailure.cancelled) {
        _cameraFailure = result.failure;
      }
    }
    notifyListeners();
  }

  void retake() {
    _photo = null;
    _coordinates = null;
    _locationIssue = null;
    notifyListeners();
    capturePhoto();
  }

  void discardPhoto() {
    _photo = null;
    _coordinates = null;
    _locationIssue = null;
    notifyListeners();
  }

  /// Mengambil koordinat SEKALI untuk ditandai pada foto.
  Future<void> attachLocation() async {
    if (_isLocating) return;
    _isLocating = true;
    _locationIssue = null;
    notifyListeners();
    try {
      final lokasi = await _ambilLokasiFoto.execute();
      if (lokasi.coordinates != null) {
        _coordinates = lokasi.coordinates;
      } else {
        _locationIssue = lokasi.access;
      }
    } catch (error) {
      AppLogger.error('Attach location failed', error);
      setError(
        AppLanguage.t(
          'Gagal mengambil lokasi. Pastikan GPS aktif lalu coba lagi.',
          'Failed to get location. Make sure GPS is on and try again.',
        ),
      );
    }
    _isLocating = false;
    notifyListeners();
  }

  Future<bool> submit({String note = ''}) async {
    final photo = _photo;
    final place = _selectedPlace;
    if (photo == null || place == null || _isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();

    final submission = PlacePhotoSubmission(
      placeId: place.id,
      placeName: place.title,
      localPath: photo.path,
      sizeBytes: photo.sizeBytes,
      capturedAt: photo.capturedAt,
      latitude: _coordinates?.latitude,
      longitude: _coordinates?.longitude,
      note: note.trim(),
    );
    final ok = await runGuarded(() async {
      await _kirimFotoTempat.execute(isAdmin: isAdmin, submission: submission);
      return true;
    }, trackStatus: false);

    _isSubmitting = false;
    if (ok == true) {
      _submissions = await _ambilRiwayatFoto.execute();
      _photo = null;
      _coordinates = null;
    }
    notifyListeners();
    return ok == true;
  }

  Future<bool> openAppSettings() => _ambilFotoTempat.bukaPengaturanKamera();

  Future<bool> openLocationSettings() => _ambilLokasiFoto.bukaPengaturanLokasi();
}
